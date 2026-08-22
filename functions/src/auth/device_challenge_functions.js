import { https as httpsv1, runWith } from 'firebase-functions/v1';
import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';
import { getMessaging } from 'firebase-admin/messaging';
import crypto from 'crypto';
import { P } from '../paths.js';
import { sendDeviceLoginOtpEmail } from './otp_email.js';

const db = () => getFirestore();

function hashOtp(challengeId, otp) {
  return crypto
    .createHash('sha256')
    .update(`${challengeId}:${String(otp).trim()}`)
    .digest('hex');
}

function maskEmail(email) {
  if (!email || typeof email !== 'string') return '';
  const parts = email.split('@');
  if (parts.length !== 2) return email;
  const [user, domain] = parts;
  if (user.length <= 2) {
    return `${user[0]}*@${domain}`;
  }
  const visiblePrefix = user.slice(0, 2);
  return `${visiblePrefix}${'*'.repeat(Math.max(1, user.length - 2))}@${domain}`;
}

/**
 * Helper to dispatch FCM and OneSignal push notifications across user's registered tokens
 */
async function sendPushToActiveDevice(uid, estateId, title, body, data = {}) {
  // 1. OneSignal Direct Dispatch
  try {
    const oneSignalApiKey = process.env.ONESIGNAL_API_KEY || "MzE3ODFiYjEtMDMwMC00ZmQ4LThkOTMtN2MyYmMwYjEwMDhm";
    const oneSignalAppId = process.env.ONESIGNAL_APP_ID || "4b4528f3-4738-4dc5-ba04-d2804944fb15";

    const osPayload = {
      app_id: oneSignalAppId,
      target_channel: 'push',
      include_external_user_ids: [uid],
      include_aliases: {
        external_id: [uid],
      },
      headings: { en: title },
      contents: { en: body },
      data: {
        notification_type: 'device_login_challenge',
        type: 'device_login_challenge',
        route: '/device-challenge-approval',
        ...data,
      },
      priority: 10,
      android_channel_id: '6551689c-5752-47db-a6db-a4182a311c10',
    };

    const osRes = await fetch("https://onesignal.com/api/v1/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Basic ${oneSignalApiKey}`,
      },
      body: JSON.stringify(osPayload),
    });
    const osBody = await osRes.text();
    console.log(`[DEVICE CHALLENGE] OneSignal push sent for ${uid}, status: ${osRes.status}, body: ${osBody}`);
  } catch (osErr) {
    console.error(`[DEVICE CHALLENGE] OneSignal push dispatch failed for ${uid}:`, osErr);
  }

  // 2. FCM Multicast Dispatch
  try {
    const tokens = new Set();

    // Top-level user tokens
    const userDoc = await db().collection('users').doc(uid).get();
    if (userDoc.exists) {
      const uData = userDoc.data();
      if (uData.fcm_token) tokens.add(uData.fcm_token);
      if (uData.fcmToken) tokens.add(uData.fcmToken);
      if (Array.isArray(uData.fcm_tokens)) {
        uData.fcm_tokens.forEach((t) => t && tokens.add(t));
      }
    }

    // Estate-scoped token
    if (estateId) {
      const estateTokenDoc = await db()
        .collection('estates')
        .doc(estateId)
        .collection('tokens')
        .doc(uid)
        .get();
      if (estateTokenDoc.exists) {
        const tData = estateTokenDoc.data();
        if (tData.token) tokens.add(tData.token);
        if (tData.fcm_token) tokens.add(tData.fcm_token);
      }
    }

    const tokenList = Array.from(tokens).filter(Boolean);
    if (tokenList.length > 0) {
      const messaging = getMessaging();
      const payload = {
        notification: { title, body },
        data: {
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
          notification_type: 'device_login_challenge',
          type: 'device_login_challenge',
          route: '/device-challenge-approval',
          ...data,
        },
        tokens: tokenList,
      };

      const response = await messaging.sendEachForMulticast(payload);
      console.log(
        `[DEVICE CHALLENGE] Sent FCM push to ${tokenList.length} devices for ${uid}. Success: ${response.successCount}`
      );
    }
  } catch (err) {
    console.error(`[DEVICE CHALLENGE] Failed to send FCM push to user ${uid}:`, err);
  }
}

/**
 * initiateDeviceLoginChallenge - HTTPS Callable Function
 *
 * Called during login when credentials are valid to check if device is active.
 * If user has an active session on another device, creates a challenge doc and pushes alert.
 */
export const initiateDeviceLoginChallenge = runWith({
  timeoutSeconds: 60,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  const { uid, estateId, newDeviceId, newDeviceName } = data || {};

  if (!uid || typeof uid !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid uid is required.');
  }
  if (!newDeviceId || typeof newDeviceId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid newDeviceId is required.');
  }

  const cleanDeviceName = (newDeviceName || 'New Mobile Device').trim();

  // 1. Fetch user doc from /users/{uid}
  const userRef = db().collection('users').doc(uid);
  const userDoc = await userRef.get();

  if (!userDoc.exists) {
    throw new httpsv1.HttpsError('not-found', 'User record not found.');
  }

  const userData = userDoc.data() || {};
  const activeDeviceId = userData.active_device_id;
  const activeDeviceName = userData.active_device_name || 'Primary Device';
  const effectiveEstateId = estateId || userData.estateId || userData.estate_id || null;

  // Security guard accounts are exempt from multi-device challenge
  const userType = userData.user_type || userData.userType;
  if (userType === 'security') {
    // Directly allow & update active device
    await userRef.set(
      {
        active_device_id: newDeviceId,
        active_device_name: cleanDeviceName,
        active_device_updated_at: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
    return { status: 'allowed' };
  }

  // If no active device registered or current device matches active device
  if (!activeDeviceId || activeDeviceId === newDeviceId) {
    await userRef.set(
      {
        active_device_id: newDeviceId,
        active_device_name: cleanDeviceName,
        active_device_updated_at: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
    return { status: 'allowed' };
  }

  // 2. Active device mismatch -> Challenge required
  const challengeId = crypto.randomUUID();
  const challengeRef = db().collection(P.loginChallenges).doc(challengeId);

  const expiresAt = Timestamp.fromDate(new Date(Date.now() + 5 * 60 * 1000)); // 5 minutes

  await challengeRef.set({
    challenge_id: challengeId,
    uid,
    estate_id: effectiveEstateId,
    new_device_id: newDeviceId,
    requester_device_id: newDeviceId,
    new_device_name: cleanDeviceName,
    requester_device_name: cleanDeviceName,
    active_device_id: activeDeviceId,
    active_device_name: activeDeviceName,
    status: 'pending',
    user_email: userData.email || '',
    user_name: userData.name || '',
    created_at: FieldValue.serverTimestamp(),
    expires_at: expiresAt,
  });

  // 3. Send high-priority push notification to active device
  await sendPushToActiveDevice(
    uid,
    effectiveEstateId,
    '🔔 Security Alert: New Login Attempt',
    `Someone is attempting to log in from ${cleanDeviceName}. Tap to review and approve.`,
    {
      challenge_id: challengeId,
      requester_device_name: cleanDeviceName,
      requester_device_id: newDeviceId,
      uid,
    }
  );

  return {
    status: 'challenge_required',
    challengeId,
    activeDeviceName,
    maskedEmail: maskEmail(userData.email),
    expiresAt: expiresAt.toMillis(),
  };
});

/**
 * respondDeviceLoginChallenge - HTTPS Callable Function
 *
 * Invoked by active device to Approve or Deny the pending login challenge.
 */
export const respondDeviceLoginChallenge = runWith({
  timeoutSeconds: 60,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  const { challengeId, action, uid } = data || {};

  if (!challengeId || typeof challengeId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid challengeId is required.');
  }
  if (action !== 'approve' && action !== 'reject') {
    throw new httpsv1.HttpsError('invalid-argument', 'Action must be "approve" or "reject".');
  }

  const challengeRef = db().collection(P.loginChallenges).doc(challengeId);
  const challengeDoc = await challengeRef.get();

  if (!challengeDoc.exists) {
    throw new httpsv1.HttpsError('not-found', 'Login challenge not found.');
  }

  const challenge = challengeDoc.data();
  if (challenge.status !== 'pending') {
    return { success: false, message: `Challenge already marked as ${challenge.status}` };
  }

  // Check challenge expiration (5-minute window)
  if (challenge.expires_at && challenge.expires_at.toMillis() < Date.now()) {
    await challengeRef.update({
      status: 'expired',
      expired_at: FieldValue.serverTimestamp(),
    });
    throw new httpsv1.HttpsError(
      'deadline-exceeded',
      'This login challenge has expired. Please initiate a new login attempt.'
    );
  }

  const targetUid = uid || challenge.uid;

  if (action === 'approve') {
    const batch = db().batch();

    // 1. Mark challenge approved
    batch.update(challengeRef, {
      status: 'approved',
      responded_at: FieldValue.serverTimestamp(),
    });

    // 2. Set new active device on /users/{uid}
    const userRef = db().collection('users').doc(targetUid);
    const approvedDeviceId = challenge.requester_device_id || challenge.new_device_id || '';
    const approvedDeviceName = challenge.requester_device_name || challenge.new_device_name || 'Primary Device';

    batch.set(
      userRef,
      {
        active_device_id: approvedDeviceId,
        active_device_name: approvedDeviceName,
        active_device_updated_at: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    // 3. Clear old estate-scoped token doc to purge old device tokens
    if (challenge.estate_id) {
      const estateTokenRef = db()
        .collection('estates')
        .doc(challenge.estate_id)
        .collection('tokens')
        .doc(targetUid);
      batch.delete(estateTokenRef);
    }

    await batch.commit();
    console.log(`[DEVICE CHALLENGE] Challenge ${challengeId} APPROVED for user ${targetUid}`);

    return { success: true, message: 'Challenge approved. New device activated.' };
  } else {
    // Reject
    await challengeRef.update({
      status: 'rejected',
      responded_at: FieldValue.serverTimestamp(),
    });
    console.log(`[DEVICE CHALLENGE] Challenge ${challengeId} REJECTED for user ${targetUid}`);

    return { success: true, message: 'Challenge rejected.' };
  }
});

/**
 * claimApprovedDeviceSession - HTTPS Callable Function
 *
 * Called by Device B once challenge status is confirmed 'approved'.
 * Verifies requester device, marks session as claimed (one-time use),
 * and mints a Firebase Custom Auth Token so Device B can sign in cleanly.
 */
export const claimApprovedDeviceSession = runWith({
  timeoutSeconds: 30,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  const { challengeId, newDeviceId } = data || {};

  if (!challengeId || typeof challengeId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid challengeId is required.');
  }

  const challengeRef = db().collection(P.loginChallenges).doc(challengeId);

  let targetUid = '';
  let targetEstateId = null;

  // Atomically verify and consume the approved challenge
  await db().runTransaction(async (transaction) => {
    const challengeDoc = await transaction.get(challengeRef);

    if (!challengeDoc.exists) {
      throw new httpsv1.HttpsError('not-found', 'Login challenge not found.');
    }

    const challenge = challengeDoc.data();

    // Check expiration
    if (challenge.expires_at && challenge.expires_at.toMillis() < Date.now()) {
      transaction.update(challengeRef, {
        status: 'expired',
        expired_at: FieldValue.serverTimestamp(),
      });
      throw new httpsv1.HttpsError(
        'deadline-exceeded',
        'This login challenge has expired. Please initiate a new login attempt.'
      );
    }

    if (challenge.status !== 'approved') {
      if (challenge.status === 'claimed') {
        const expectedDeviceId =
          challenge.claimed_by_device_id ||
          challenge.requester_device_id ||
          challenge.new_device_id;
        if (newDeviceId && expectedDeviceId && expectedDeviceId !== newDeviceId) {
          throw new httpsv1.HttpsError(
            'permission-denied',
            'This login authorization was claimed by a different device.'
          );
        }
        targetUid = challenge.uid;
        targetEstateId = challenge.estate_id;
        // Safe idempotent recovery: exit transaction cleanly and re-mint token below
        return;
      }
      throw new httpsv1.HttpsError(
        'failed-precondition',
        `Challenge status is '${challenge.status}', not approved.`
      );
    }

    if (challenge.claimed_at) {
      throw new httpsv1.HttpsError(
        'permission-denied',
        'This login session has already been claimed.'
      );
    }

    const expectedDeviceId = challenge.requester_device_id || challenge.new_device_id;
    if (newDeviceId && expectedDeviceId && expectedDeviceId !== newDeviceId) {
      throw new httpsv1.HttpsError(
        'permission-denied',
        'Device identifier does not match the original login requester.'
      );
    }

    targetUid = challenge.uid;
    targetEstateId = challenge.estate_id;
    const finalActiveDeviceId = newDeviceId || expectedDeviceId;
    const finalActiveDeviceName = challenge.requester_device_name || challenge.new_device_name || 'Primary Device';

    // Transition status to 'claimed' for one-time replay protection
    transaction.update(challengeRef, {
      status: 'claimed',
      claimed_at: FieldValue.serverTimestamp(),
      claimed_by_device_id: finalActiveDeviceId,
    });

    // Ensure users/{uid} is explicitly set to Device B as the active device
    const userRef = db().collection('users').doc(targetUid);
    transaction.set(
      userRef,
      {
        active_device_id: finalActiveDeviceId,
        active_device_name: finalActiveDeviceName,
        active_device_updated_at: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
  });

  // Generate Firebase Custom Auth Token after transaction successfully commits
  const customToken = await getAuth().createCustomToken(targetUid);

  console.log(`[DEVICE CHALLENGE] Session claimed and token minted for challenge ${challengeId}, user ${targetUid}`);

  return {
    success: true,
    customToken,
    uid: targetUid,
    estateId: targetEstateId,
  };
});

/**
 * sendLoginChallengeOtp - HTTPS Callable Function
 *
 * Sends a 6-digit OTP to user's registered email when active device is lost/unavailable.
 */
export const sendLoginChallengeOtp = runWith({
  timeoutSeconds: 60,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  const { challengeId, uid } = data || {};

  if (!challengeId || typeof challengeId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid challengeId is required.');
  }

  const challengeRef = db().collection(P.loginChallenges).doc(challengeId);
  const challengeDoc = await challengeRef.get();

  if (!challengeDoc.exists) {
    throw new httpsv1.HttpsError('not-found', 'Login challenge not found.');
  }

  const challenge = challengeDoc.data();
  const targetUid = uid || challenge.uid;

  if (challenge.status !== 'pending') {
    throw new httpsv1.HttpsError(
      'failed-precondition',
      `Cannot request verification code. Challenge status is already '${challenge.status}'.`
    );
  }

  // Check parent challenge expiration
  if (challenge.expires_at && challenge.expires_at.toMillis() < Date.now()) {
    await challengeRef.update({
      status: 'expired',
      expired_at: FieldValue.serverTimestamp(),
    });
    throw new httpsv1.HttpsError(
      'deadline-exceeded',
      'This login challenge has expired. Please initiate a new login attempt.'
    );
  }

  // Server-side rate limiting: 60s cooldown between OTP dispatches
  if (challenge.otp_sent_at) {
    const lastSentMillis = challenge.otp_sent_at.toMillis
      ? challenge.otp_sent_at.toMillis()
      : new Date(challenge.otp_sent_at).getTime();
    const elapsedSeconds = (Date.now() - lastSentMillis) / 1000;
    if (elapsedSeconds < 60) {
      const waitTime = Math.ceil(60 - elapsedSeconds);
      throw new httpsv1.HttpsError(
        'resource-exhausted',
        `Please wait ${waitTime} seconds before requesting a new verification code.`
      );
    }
  }

  // Retrieve user email
  let email = challenge.user_email;
  let name = challenge.user_name;

  if (!email) {
    const userDoc = await db().collection('users').doc(targetUid).get();
    if (userDoc.exists) {
      email = userDoc.data()?.email;
      name = name || userDoc.data()?.name;
    }
  }

  if (!email) {
    try {
      const authUser = await getAuth().getUser(targetUid);
      email = authUser.email;
      name = name || authUser.displayName;
    } catch (e) {
      console.error('[DEVICE CHALLENGE] Failed to get Auth user:', e);
    }
  }

  if (!email) {
    throw new httpsv1.HttpsError(
      'failed-precondition',
      'No email address is associated with this account. Please contact estate management.'
    );
  }

  // Generate 6-digit OTP
  const otpNumber = crypto.randomInt(100000, 999999);
  const otpString = String(otpNumber);
  const otpHash = hashOtp(challengeId, otpString);

  const otpExpiresAt = Timestamp.fromDate(new Date(Date.now() + 10 * 60 * 1000)); // 10 minutes

  await challengeRef.update({
    otp_code_hash: otpHash,
    otp_attempts: 0,
    otp_expires_at: otpExpiresAt,
    otp_sent_at: FieldValue.serverTimestamp(),
    user_email: email,
    user_name: name || '',
  });

  // Dispatch email
  await sendDeviceLoginOtpEmail({
    email,
    name,
    otp: otpString,
    deviceName: challenge.requester_device_name,
    expiresInMinutes: 10,
  });

  return {
    success: true,
    maskedEmail: maskEmail(email),
    expiresAt: otpExpiresAt.toMillis(),
  };
});

/**
 * verifyLoginChallengeOtp - HTTPS Callable Function
 *
 * Validates the email OTP within an atomic transaction and returns a Firebase Custom Auth Token.
 */
export const verifyLoginChallengeOtp = runWith({
  timeoutSeconds: 60,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  const { challengeId, uid, otp, newDeviceId, newDeviceName } = data || {};

  if (!challengeId || typeof challengeId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid challengeId is required.');
  }
  if (!otp || typeof otp !== 'string' || otp.trim().length !== 6) {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid 6-digit OTP is required.');
  }

  const challengeRef = db().collection(P.loginChallenges).doc(challengeId);

  let targetUid = uid;
  let effectiveDeviceId = newDeviceId;
  let effectiveDeviceName = newDeviceName;

  const txResult = await db().runTransaction(async (transaction) => {
    const challengeDoc = await transaction.get(challengeRef);

    if (!challengeDoc.exists) {
      throw new httpsv1.HttpsError('not-found', 'Login challenge not found.');
    }

    const challenge = challengeDoc.data();
    targetUid = targetUid || challenge.uid;
    effectiveDeviceId = effectiveDeviceId || challenge.requester_device_id;
    effectiveDeviceName = effectiveDeviceName || challenge.requester_device_name;

    if (challenge.status !== 'pending') {
      if (
        challenge.status === 'claimed' &&
        challenge.claimed_by_device_id === effectiveDeviceId &&
        (challenge.uid === targetUid || !targetUid)
      ) {
        targetUid = challenge.uid;
        // Safe idempotent recovery: exit transaction cleanly and re-mint token below
        return null;
      }
      throw new httpsv1.HttpsError(
        'failed-precondition',
        `Challenge is already ${challenge.status}.`
      );
    }

    // Check challenge expiration
    if (challenge.expires_at && challenge.expires_at.toMillis() < Date.now()) {
      transaction.update(challengeRef, {
        status: 'expired',
        expired_at: FieldValue.serverTimestamp(),
      });
      throw new httpsv1.HttpsError(
        'deadline-exceeded',
        'This login challenge has expired. Please initiate a new login attempt.'
      );
    }

    if (!challenge.otp_code_hash) {
      throw new httpsv1.HttpsError(
        'failed-precondition',
        'No OTP has been requested for this challenge. Please tap "Verify via Email" first.'
      );
    }

    // Check OTP expiration
    if (challenge.otp_expires_at && challenge.otp_expires_at.toMillis() < Date.now()) {
      throw new httpsv1.HttpsError(
        'deadline-exceeded',
        'This verification code has expired. Please request a new code.'
      );
    }

    // Check rate limit (max 5 attempts)
    const currentAttempts = challenge.otp_attempts || 0;
    if (currentAttempts >= 5) {
      throw new httpsv1.HttpsError(
        'resource-exhausted',
        'Too many incorrect attempts. Please request a new verification code.'
      );
    }

    // Compare salted hash
    const inputHash = hashOtp(challengeId, otp);
    if (inputHash !== challenge.otp_code_hash) {
      transaction.update(challengeRef, {
        otp_attempts: FieldValue.increment(1),
      });
      return { 
        errorType: 'invalid-argument', 
        errorMessage: 'Invalid verification code. Please check and try again.' 
      };
    }

    // OTP verified! Apply state changes in transaction
    transaction.update(challengeRef, {
      status: 'claimed',
      verified_via: 'email_otp',
      responded_at: FieldValue.serverTimestamp(),
      claimed_at: FieldValue.serverTimestamp(),
      claimed_by_device_id: effectiveDeviceId,
    });

    const userRef = db().collection('users').doc(targetUid);
    transaction.set(
      userRef,
      {
        active_device_id: effectiveDeviceId,
        active_device_name: effectiveDeviceName,
        active_device_updated_at: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    if (challenge.estate_id) {
      const estateTokenRef = db()
        .collection('estates')
        .doc(challenge.estate_id)
        .collection('tokens')
        .doc(targetUid);
      transaction.delete(estateTokenRef);
    }
    return null;
  });

  if (txResult && txResult.errorType) {
    throw new httpsv1.HttpsError(txResult.errorType, txResult.errorMessage);
  }

  // Mint Firebase Custom Auth Token so Device B can authenticate cleanly
  const customToken = await getAuth().createCustomToken(targetUid);

  console.log(`[DEVICE CHALLENGE] OTP verified! Device ${effectiveDeviceId} activated for ${targetUid}`);

  return {
    success: true,
    message: 'OTP verified successfully. Device activated.',
    customToken,
  };
});

/**
 * cancelDeviceLoginChallenge - HTTPS Callable Function
 *
 * Called when challenger cancels login attempt on the wait screen.
 */
export const cancelDeviceLoginChallenge = runWith({
  timeoutSeconds: 30,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  const { challengeId } = data || {};

  if (!challengeId || typeof challengeId !== 'string') {
    return { success: false, message: 'challengeId is required.' };
  }

  try {
    const challengeRef = db().collection(P.loginChallenges).doc(challengeId);
    const challengeDoc = await challengeRef.get();
    if (challengeDoc.exists) {
      const currentStatus = challengeDoc.data()?.status;
      if (currentStatus === 'pending') {
        await challengeRef.update({
          status: 'cancelled',
          cancelled_at: FieldValue.serverTimestamp(),
        });
      }
    }
    return { success: true };
  } catch (e) {
    console.error('[DEVICE CHALLENGE] Error cancelling challenge:', e);
    return { success: false, error: e.message };
  }
});
