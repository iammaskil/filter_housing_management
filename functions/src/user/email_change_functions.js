import { https as httpsv1, runWith } from 'firebase-functions/v1';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';
import { getMessaging } from 'firebase-admin/messaging';
import { P } from '../paths.js';
import { sendStandardEmail } from '../email/email_templates.js';

const db = () => getFirestore();

/**
 * Helper to send FCM push notification to a user across their registered tokens
 */
async function sendPushToUser(uid, estateId, title, body, data = {}) {
  try {
    const tokens = new Set();

    // 1. Top-level user tokens
    const userDoc = await db().collection('users').doc(uid).get();
    if (userDoc.exists) {
      const uData = userDoc.data();
      if (uData.fcm_token) tokens.add(uData.fcm_token);
      if (uData.fcmToken) tokens.add(uData.fcmToken);
      if (Array.isArray(uData.fcm_tokens)) {
        uData.fcm_tokens.forEach((t) => t && tokens.add(t));
      }
    }

    // 2. Devices subcollection
    const devicesSnap = await db()
      .collection('users')
      .doc(uid)
      .collection('devices')
      .get();
    devicesSnap.docs.forEach((doc) => {
      const d = doc.data();
      if (d.fcm_token) tokens.add(d.fcm_token);
      if (d.token) tokens.add(d.token);
    });

    // 3. Estate-scoped tokens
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
    if (tokenList.length === 0) {
      console.log(`[PUSH] No active push tokens found for user: ${uid}`);
      return;
    }

    const messaging = getMessaging();
    const payload = {
      notification: { title, body },
      data: {
        click_action: 'FLUTTER_NOTIFICATION_CLICK',
        notification_type: data.notification_type || 'notice',
        ...data,
      },
      tokens: tokenList,
    };

    const response = await messaging.sendEachForMulticast(payload);
    console.log(
      `[PUSH] Sent to ${tokenList.length} devices for ${uid}. Success: ${response.successCount}, Failure: ${response.failureCount}`
    );
  } catch (err) {
    console.error(`[PUSH] Failed to send push to user ${uid}:`, err);
  }
}

/**
 * approveEmailChangeRequest - HTTPS Callable Function
 *
 * Invoked by Filter Admin to immediately update a resident's email in Firebase Auth
 * and synchronize Firestore docs, in-app notices, and push notifications.
 */
export const approveEmailChangeRequest = runWith({
  timeoutSeconds: 120,
  memory: '512MB',
}).https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new httpsv1.HttpsError(
      'unauthenticated',
      'Must be logged in as an administrator.'
    );
  }

  const { uid, newEmail, estateId, adminName } = data;

  if (!uid || typeof uid !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid uid is required.');
  }
  if (!newEmail || typeof newEmail !== 'string') {
    throw new httpsv1.HttpsError(
      'invalid-argument',
      'Valid newEmail is required.'
    );
  }

  const trimmedNewEmail = newEmail.trim().toLowerCase();
  const reviewer = adminName || 'Filter Super Admin';

  console.log(
    `🚀 Approving email change for user: ${uid} -> ${trimmedNewEmail} by ${reviewer}`
  );

  try {
    // 1. Update Firebase Auth User
    const auth = getAuth();
    await auth.updateUser(uid, { email: trimmedNewEmail });
    console.log(`✅ Firebase Auth email updated for UID: ${uid}`);

    const batch = db().batch();

    // 2. Update top-level /users/{uid}
    const userRef = db().collection('users').doc(uid);
    batch.set(
      userRef,
      {
        email: trimmedNewEmail,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    // 3. Update estate-scoped user docs
    if (estateId) {
      const estateUserRef = db()
        .collection('estates')
        .doc(estateId)
        .collection('users')
        .doc(uid);
      batch.set(
        estateUserRef,
        {
          email: trimmedNewEmail,
          updated_at: FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
    }

    // 4. Update email_change_requests/{uid}
    const reqRef = db().collection(P.emailChangeRequests).doc(uid);
    batch.set(
      reqRef,
      {
        status: 'approved',
        reviewed_at: FieldValue.serverTimestamp(),
        reviewed_by: reviewer,
      },
      { merge: true }
    );

    // 5. Update incoming admin notice for audit history
    const incomingNoticeRef = db()
      .collection(P.adminNotices)
      .doc(`email_req_${uid}`);
    batch.set(
      incomingNoticeRef,
      {
        status: 'approved',
        details: `Email change request for resident approved to ${trimmedNewEmail}.`,
        reviewed_at: FieldValue.serverTimestamp(),
        reviewed_by: reviewer,
        updated_at: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    // 6. Create Resident-facing In-App Notice in admin_notices
    const residentNoticeId = `email_appr_${uid}_${Date.now()}`;
    const residentNoticeRef = db()
      .collection(P.adminNotices)
      .doc(residentNoticeId);
    batch.set(residentNoticeRef, {
      id: residentNoticeId,
      title: 'Email Address Updated',
      details: `Your login email address has been successfully updated to ${trimmedNewEmail}. Please use this new email for future logins.`,
      body: `Your login email address has been successfully updated to ${trimmedNewEmail}.`,
      notification_type: 'notice',
      notification_target: 'resident',
      target_role: 'resident',
      target_uid: [uid],
      target_uids: [uid],
      target_streets: [],
      users_viewed: [],
      general: false,
      is_shown_to_resident: true,
      estate_id: estateId || '',
      estate_ids: estateId ? [estateId] : [],
      source: 'admin',
      created_date: FieldValue.serverTimestamp(),
      created_at: FieldValue.serverTimestamp(),
    });

    await batch.commit();
    console.log(`✅ Firestore docs and resident notice committed for ${uid}`);

    // 7. Send Push Notification to Resident
    await sendPushToUser(
      uid,
      estateId,
      'Email Address Updated',
      `Your login email address has been successfully updated to ${trimmedNewEmail}.`,
      {
        notification_type: 'notice',
        target_uid: uid,
      }
    );

    // 8. Dispatch Email Confirmation to new address
    try {
      await sendStandardEmail({
        to: trimmedNewEmail,
        subject: 'Your Filter Login Email Has Been Updated',
        title: 'Email Address Update Approved',
        message: [
          `Your login email address has been successfully updated to: <strong>${trimmedNewEmail}</strong>.`,
          'Please use this email address for all future logins to your Filter mobile app and resident portal.',
          'If you did not request this change, please contact estate administration immediately.'
        ],
        senderName: 'Filter Security & Administration',
        dictionary: {
          'New Email': trimmedNewEmail,
          'Approved By': reviewer,
          'Date': new Date().toLocaleDateString('en-NG', { dateStyle: 'long' }),
        },
      });
    } catch (e) {
      console.warn(`[EMAIL CHANGE] Could not send confirmation email to ${trimmedNewEmail}:`, e.message);
    }

    return {
      success: true,
      message: `Email successfully updated to ${trimmedNewEmail}`,
    };
  } catch (error) {
    console.error(`❌ Error approving email change for ${uid}:`, error);
    throw new httpsv1.HttpsError(
      'internal',
      error.message || 'Failed to approve email change request.'
    );
  }
});

/**
 * rejectEmailChangeRequest - HTTPS Callable Function
 *
 * Invoked by Filter Admin to reject an email change request with a mandatory reason.
 */
export const rejectEmailChangeRequest = runWith({
  timeoutSeconds: 60,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new httpsv1.HttpsError(
      'unauthenticated',
      'Must be logged in as an administrator.'
    );
  }

  const { uid, rejectionReason, estateId, adminName } = data;

  if (!uid || typeof uid !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid uid is required.');
  }
  if (!rejectionReason || typeof rejectionReason !== 'string') {
    throw new httpsv1.HttpsError(
      'invalid-argument',
      'Rejection reason is mandatory.'
    );
  }

  const reviewer = adminName || 'Filter Super Admin';
  const reason = rejectionReason.trim();

  console.log(
    `🚀 Rejecting email change for user: ${uid}. Reason: ${reason} by ${reviewer}`
  );

  try {
    const batch = db().batch();

    // 1. Update email_change_requests/{uid}
    const reqRef = db().collection(P.emailChangeRequests).doc(uid);
    batch.set(
      reqRef,
      {
        status: 'rejected',
        rejection_reason: reason,
        reviewed_at: FieldValue.serverTimestamp(),
        reviewed_by: reviewer,
      },
      { merge: true }
    );

    // 2. Update incoming admin notice for audit history
    const incomingNoticeRef = db()
      .collection(P.adminNotices)
      .doc(`email_req_${uid}`);
    batch.set(
      incomingNoticeRef,
      {
        status: 'rejected',
        rejection_reason: reason,
        details: `Email change request was rejected. Note: ${reason}`,
        reviewed_at: FieldValue.serverTimestamp(),
        reviewed_by: reviewer,
        updated_at: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    // 3. Create Resident-facing In-App Notice in admin_notices
    const residentNoticeId = `email_rej_${uid}_${Date.now()}`;
    const residentNoticeRef = db()
      .collection(P.adminNotices)
      .doc(residentNoticeId);
    batch.set(residentNoticeRef, {
      id: residentNoticeId,
      title: 'Email Change Request Rejected',
      details: `Your request to change your email was not approved. Note from Admin: ${reason}`,
      body: `Your request to change your email was not approved. Note from Admin: ${reason}`,
      notification_type: 'notice',
      notification_target: 'resident',
      target_role: 'resident',
      target_uid: [uid],
      target_uids: [uid],
      target_streets: [],
      users_viewed: [],
      general: false,
      is_shown_to_resident: true,
      estate_id: estateId || '',
      estate_ids: estateId ? [estateId] : [],
      source: 'admin',
      created_date: FieldValue.serverTimestamp(),
      created_at: FieldValue.serverTimestamp(),
    });

    await batch.commit();
    console.log(`✅ Rejection status and resident notice committed for ${uid}`);

    // 4. Send Push Notification to Resident
    await sendPushToUser(
      uid,
      estateId,
      'Email Change Request Update',
      `Your email change request was not approved. Note: ${reason}`,
      {
        notification_type: 'notice',
        target_uid: uid,
      }
    );

    // 5. Dispatch rejection email to user's current email
    try {
      const userDoc = await db().collection('users').doc(uid).get();
      const currentEmail = userDoc.data()?.email;
      if (currentEmail) {
        await sendStandardEmail({
          to: currentEmail,
          subject: 'Update Regarding Your Email Change Request',
          title: 'Email Change Request Update',
          message: [
            'Your request to update your account email was not approved by administration.',
            `<strong>Admin Note:</strong> ${reason}`,
            'If you have questions or believe this is an error, please contact your estate management office.'
          ],
          senderName: 'Filter Administration',
          dictionary: {
            'Status': 'Not Approved',
            'Reason': reason,
            'Reviewed By': reviewer,
          },
        });
      }
    } catch (e) {
      console.warn(`[EMAIL CHANGE] Could not send rejection email:`, e.message);
    }

    return {
      success: true,
      message: 'Email change request rejected successfully.',
    };
  } catch (error) {
    console.error(`❌ Error rejecting email change for ${uid}:`, error);
    throw new httpsv1.HttpsError(
      'internal',
      error.message || 'Failed to reject email change request.'
    );
  }
});
