import { https as httpsv1, pubsub } from 'firebase-functions/v1';
import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';

const db = () => getFirestore();

/**
 * requestResidentSelfDeactivation - HTTPS Callable Cloud Function
 *
 * Allows a resident to request self-deactivation (initiating 30-day grace period):
 * - If Principal Resident: Deactivates principal + all household members, disables Auth for all, blocks all cards.
 * - If Member Resident: Deactivates ONLY member, disables ONLY member Auth, blocks ONLY member cards, removes from unit_members array.
 */
export const requestResidentSelfDeactivation = httpsv1.onCall(async (data, context) => {
  if (!context.auth) {
    throw new httpsv1.HttpsError('unauthenticated', 'Must be logged in to request account deactivation.');
  }

  const callerUid = context.auth.uid;
  const estateId = data.estateId;

  if (!estateId || typeof estateId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid estateId string is required.');
  }

  const userRef = db().collection('estates').doc(estateId).collection('users').doc(callerUid);
  const userDoc = await userRef.get();

  if (!userDoc.exists) {
    throw new httpsv1.HttpsError('not-found', 'Resident account document not found.');
  }

  const userData = userDoc.data();
  const isPrincipal = userData.is_principal === true || userData.role === 'principal' || userData.user_type === 'user' && !userData.principal_resident_id;
  const principalResidentId = userData.principal_resident_id;

  const now = Timestamp.now();
  console.log(`🚀 Requesting self-deactivation for user ${callerUid} (isPrincipal: ${isPrincipal}) in estate ${estateId}`);

  try {
    if (isPrincipal) {
      // ── PRINCIPAL RESIDENT DEACTIVATION ────────────────────────────
      const unitMembers = Array.isArray(userData.unit_members) ? userData.unit_members : (Array.isArray(userData.unitMembers) ? userData.unitMembers : []);

      // Gather member documents
      const membersSnapshot = await db().collection('estates').doc(estateId).collection('users')
        .where('principal_resident_id', '==', callerUid)
        .get();

      const memberUids = new Set(unitMembers);
      membersSnapshot.docs.forEach((doc) => memberUids.add(doc.id));

      const allHouseholdUids = [callerUid, ...Array.from(memberUids)];

      // Batch update Firestore for principal & all household members
      const batch = db().batch();
      for (const uid of allHouseholdUids) {
        const ref = db().collection('estates').doc(estateId).collection('users').doc(uid);
        batch.set(ref, { is_deactivated: true, deactivated_at: now }, { merge: true });
      }

      // Block all active cards for household
      const cardsSnapshot = await db().collection('active_cards').where('estate_id', '==', estateId).get();
      for (const cardDoc of cardsSnapshot.docs) {
        const cData = cardDoc.data();
        if (allHouseholdUids.includes(cData.user_id) || allHouseholdUids.includes(cData.principal_resident_id) || cData.principal_resident_id === callerUid) {
          batch.update(cardDoc.ref, { is_blocked: true });
        }
      }

      await batch.commit();

      // Disable Auth accounts for principal & all household members
      for (const uid of allHouseholdUids) {
        try {
          await getAuth().updateUser(uid, { disabled: true });
        } catch (err) {
          console.warn(`Could not disable Auth account for ${uid}:`, err.message);
        }
      }

      return {
        success: true,
        message: 'Your account and household members have been deactivated for a 30-day grace period before permanent deletion.',
        deactivatedUids: allHouseholdUids,
      };
    } else {
      // ── MEMBER RESIDENT DEACTIVATION ONLY ──────────────────────────
      const batch = db().batch();

      // 1. Mark ONLY member as deactivated
      batch.set(userRef, { is_deactivated: true, deactivated_at: now }, { merge: true });

      // 2. Remove member from Principal's unit_members array if linked
      if (principalResidentId) {
        const principalRef = db().collection('estates').doc(estateId).collection('users').doc(principalResidentId);
        batch.set(principalRef, {
          unit_members: FieldValue.arrayRemove(callerUid),
          unitMembers: FieldValue.arrayRemove(callerUid),
        }, { merge: true });
      }

      // 3. Block ONLY member's active cards
      const memberCardsSnapshot = await db().collection('active_cards')
        .where('estate_id', '==', estateId)
        .where('user_id', '==', callerUid)
        .get();

      for (const cardDoc of memberCardsSnapshot.docs) {
        batch.update(cardDoc.ref, { is_blocked: true });
      }

      await batch.commit();

      // 4. Disable ONLY member Auth account
      try {
        await getAuth().updateUser(callerUid, { disabled: true });
      } catch (err) {
        console.warn(`Could not disable Auth account for member ${callerUid}:`, err.message);
      }

      return {
        success: true,
        message: 'Your member account has been deactivated and removed from the unit. Permanent deletion will occur after 30 days.',
        deactivatedUids: [callerUid],
      };
    }
  } catch (error) {
    console.error(`❌ Error requesting self deactivation for ${callerUid}:`, error);
    throw new httpsv1.HttpsError('internal', `Failed to request account deactivation: ${error.message}`);
  }
});

/**
 * restoreDeactivatedAccount - HTTPS Callable Cloud Function
 *
 * Restores a deactivated resident account (if restored within 30 days):
 * - Re-enables Firebase Auth disabled: false.
 * - Restores is_deactivated: false in Firestore and unblocks active cards.
 */
export const restoreDeactivatedAccount = httpsv1.onCall(async (data, context) => {
  if (!context.auth) {
    throw new httpsv1.HttpsError('unauthenticated', 'Must be logged in.');
  }

  const callerUid = context.auth.uid;
  const estateId = data.estateId;

  if (!estateId || typeof estateId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid estateId string is required.');
  }

  const userRef = db().collection('estates').doc(estateId).collection('users').doc(callerUid);
  const userDoc = await userRef.get();

  if (!userDoc.exists) {
    throw new httpsv1.HttpsError('not-found', 'User document not found.');
  }

  const userData = userDoc.data();
  const isPrincipal = userData.is_principal === true || userData.role === 'principal' || (!userData.principal_resident_id && userData.user_type === 'user');
  const principalResidentId = userData.principal_resident_id;

  try {
    if (isPrincipal) {
      const unitMembers = Array.isArray(userData.unit_members) ? userData.unit_members : [];
      const allHouseholdUids = [callerUid, ...unitMembers];

      const batch = db().batch();
      for (const uid of allHouseholdUids) {
        const ref = db().collection('estates').doc(estateId).collection('users').doc(uid);
        batch.set(ref, { is_deactivated: false, deactivated_at: null }, { merge: true });
      }

      const cardsSnapshot = await db().collection('active_cards').where('estate_id', '==', estateId).get();
      for (const cardDoc of cardsSnapshot.docs) {
        const cData = cardDoc.data();
        if (allHouseholdUids.includes(cData.user_id) || allHouseholdUids.includes(cData.principal_resident_id)) {
          batch.update(cardDoc.ref, { is_blocked: false });
        }
      }

      await batch.commit();

      for (const uid of allHouseholdUids) {
        try {
          await getAuth().updateUser(uid, { disabled: false });
        } catch (_) {}
      }
    } else {
      const batch = db().batch();
      batch.set(userRef, { is_deactivated: false, deactivated_at: null }, { merge: true });

      if (principalResidentId) {
        const principalRef = db().collection('estates').doc(estateId).collection('users').doc(principalResidentId);
        batch.set(principalRef, {
          unit_members: FieldValue.arrayUnion(callerUid),
          unitMembers: FieldValue.arrayUnion(callerUid),
        }, { merge: true });
      }

      const cardsSnapshot = await db().collection('active_cards').where('estate_id', '==', estateId).where('user_id', '==', callerUid).get();
      for (const cardDoc of cardsSnapshot.docs) {
        batch.update(cardDoc.ref, { is_blocked: false });
      }

      await batch.commit();

      try {
        await getAuth().updateUser(callerUid, { disabled: false });
      } catch (_) {}
    }

    return { success: true, message: 'Account successfully restored.' };
  } catch (error) {
    console.error(`❌ Error restoring account for ${callerUid}:`, error);
    throw new httpsv1.HttpsError('internal', `Failed to restore account: ${error.message}`);
  }
});

/**
 * purgeExpiredDeactivatedAccounts - PubSub Scheduled Cloud Function
 * Runs daily at midnight (00:00 UTC) to permanently delete accounts deactivated > 30 days.
 */
export const purgeExpiredDeactivatedAccounts = pubsub.schedule('0 0 * * *').onRun(async (context) => {
  console.log('⏰ Running daily purge job for deactivated resident accounts (> 30 days)...');

  const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
  const cutoffTimestamp = Timestamp.fromDate(thirtyDaysAgo);

  const estatesSnapshot = await db().collection('estates').get();

  for (const estateDoc of estatesSnapshot.docs) {
    const estateId = estateDoc.id;

    // Query deactivated users past the 30-day cutoff
    const deactivatedSnapshot = await db().collection('estates').doc(estateId).collection('users')
      .where('is_deactivated', '==', true)
      .where('deactivated_at', '<=', cutoffTimestamp)
      .get();

    if (deactivatedSnapshot.empty) continue;

    console.log(` Found ${deactivatedSnapshot.size} expired deactivated accounts in estate ${estateId}`);

    for (const uDoc of deactivatedSnapshot.docs) {
      const uData = uDoc.data();
      const uid = uDoc.id;
      const isPrincipal = uData.is_principal === true || uData.role === 'principal' || (!uData.principal_resident_id && uData.user_type === 'user');

      try {
        if (isPrincipal) {
          // ── PURGE PRINCIPAL RESIDENT + HOUSEHOLD MEMBERS ───────────
          const membersSnapshot = await db().collection('estates').doc(estateId).collection('users')
            .where('principal_resident_id', '==', uid)
            .get();

          const membersData = membersSnapshot.docs.map((d) => d.data());
          const memberUids = membersSnapshot.docs.map((d) => d.id);

          const dependentsSnapshot = await db().collection('estates').doc(estateId).collection('dependents')
            .where('principal_resident_id', '==', uid)
            .get();
          const dependentsData = dependentsSnapshot.docs.map((d) => d.data());

          const cardsSnapshot = await db().collection('estates').doc(estateId).collection('card_requests')
            .where('principal_resident_id', '==', uid)
            .get();
          const cardsData = cardsSnapshot.docs.map((d) => d.data());

          const paymentDoc = await db().collection('estates').doc(estateId).collection('resident_billing').doc(`${uid}_dues`).get();
          const rentDoc = await db().collection('estates').doc(estateId).collection('resident_billing').doc(`${uid}_rent`).get();

          // Write archive doc
          await db().collection('estates').doc(estateId).collection('deleted_residents').doc(uid).set({
            archived_at: FieldValue.serverTimestamp(),
            estate_id: estateId,
            deleted_by: 'scheduled_30day_purge',
            principal: uData,
            members: membersData,
            dependents: dependentsData,
            cards: cardsData,
            payment: paymentDoc.exists ? paymentDoc.data() : null,
            rent: rentDoc.exists ? rentDoc.data() : null,
          });

          const uidsToPurge = [uid, ...memberUids];

          // Delete Auth accounts
          for (let i = 0; i < uidsToPurge.length; i += 1000) {
            await getAuth().deleteUsers(uidsToPurge.slice(i, i + 1000));
          }

          // Delete live Firestore docs
          const batch = db().batch();
          for (const targetUid of uidsToPurge) {
            batch.delete(db().collection('estates').doc(estateId).collection('users').doc(targetUid));
            batch.delete(db().collection('estates').doc(estateId).collection('tokens').doc(targetUid));
            batch.delete(db().collection('users').doc(targetUid));
          }

          for (const doc of dependentsSnapshot.docs) batch.delete(doc.reference);
          for (const doc of cardsSnapshot.docs) batch.delete(doc.reference);
          if (paymentDoc.exists) batch.delete(paymentDoc.ref);
          if (rentDoc.exists) batch.delete(rentDoc.ref);

          // Active cards cleanup
          const activeCardsSnapshot = await db().collection('active_cards').where('estate_id', '==', estateId).get();
          for (const cardDoc of activeCardsSnapshot.docs) {
            const cData = cardDoc.data();
            if (uidsToPurge.includes(cData.user_id) || uidsToPurge.includes(cData.principal_resident_id)) {
              batch.delete(cardDoc.ref);
            }
          }

          await batch.commit();
          console.log(` Successfully purged principal ${uid} and members:`, memberUids);
        } else {
          // ── PURGE MEMBER RESIDENT ONLY ──────────────────────────────
          const principalResidentId = uData.principal_resident_id;

          const cardsSnapshot = await db().collection('estates').doc(estateId).collection('card_requests')
            .where('target_id', '==', uid)
            .get();
          const cardsData = cardsSnapshot.docs.map((d) => d.data());

          // Write archive doc
          await db().collection('estates').doc(estateId).collection('deleted_residents').doc(uid).set({
            archived_at: FieldValue.serverTimestamp(),
            estate_id: estateId,
            deleted_by: 'scheduled_30day_purge',
            principal: uData,
            members: [],
            dependents: [],
            cards: cardsData,
            payment: null,
            rent: null,
          });

          // Delete Auth account
          await getAuth().deleteUsers([uid]);

          const batch = db().batch();

          // Remove from principal's unit_members
          if (principalResidentId) {
            const principalRef = db().collection('estates').doc(estateId).collection('users').doc(principalResidentId);
            batch.set(principalRef, {
              unit_members: FieldValue.arrayRemove(uid),
              unitMembers: FieldValue.arrayRemove(uid),
            }, { merge: true });
          }

          // Delete member live docs
          batch.delete(db().collection('estates').doc(estateId).collection('users').doc(uid));
          batch.delete(db().collection('estates').doc(estateId).collection('tokens').doc(uid));
          batch.delete(db().collection('users').doc(uid));

          for (const doc of cardsSnapshot.docs) batch.delete(doc.reference);

          const activeCardsSnapshot = await db().collection('active_cards').where('estate_id', '==', estateId).where('user_id', '==', uid).get();
          for (const cardDoc of activeCardsSnapshot.docs) {
            batch.delete(cardDoc.ref);
          }

          await batch.commit();
          console.log(` Successfully purged member resident ${uid}`);
        }
      } catch (err) {
        console.error(` Error purging deactivated user ${uid}:`, err);
      }
    }
  }
});
