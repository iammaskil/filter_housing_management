import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { isCardEligible } from './eligibility.js';
import { P } from '../paths.js';

const db = () => getFirestore();

async function syncCardToActiveCollection(cardRequest, requestId, cache = {}) {
  const nfcUid = cardRequest.nfc_uid;
  if (!nfcUid) return;

  const activeRef = db().collection('active_cards').doc(nfcUid);
  const result = await isCardEligible(cardRequest, requestId, cache);

  if (result.eligible) {
    await activeRef.set({
      nfc_uid: nfcUid,
      resident_id: cardRequest.resident_id,
      estate_id: cardRequest.estate_id,
      card_request_id: requestId,
      target_id: cardRequest.target_id,
      target_type: cardRequest.target_type,
      updated_at: FieldValue.serverTimestamp(),
    });
  } else {
    await activeRef.delete();
  }
}

async function syncAllCardsForPrincipal(principalId, estateId) {
  const snap = await db()
    .collection(P.cardRequests(estateId))
    .where('principal_resident_id', '==', principalId)
    .where('status', '==', 'issued')
    .get();

  const cache = {};
  await Promise.all(
    snap.docs.map((doc) => syncCardToActiveCollection(doc.data(), doc.id, cache))
  );
}

async function syncAllCardsForEstate(estateId) {
  const snap = await db()
    .collection(P.cardRequests(estateId))
    .where('status', '==', 'issued')
    .get();

  const cache = {};
  await Promise.all(
    snap.docs.map((doc) => syncCardToActiveCollection(doc.data(), doc.id, cache))
  );
}

/**
 * Re-evaluates every issued dependent card across all estates.
 * Called by the 5 minutes cron so schedule windows take effect within
 * ~5 minute instead of up to 1 hour.
 */
async function syncAllDependentCards() {
  const snap = await db()
    .collectionGroup('card_requests')
    .where('status', '==', 'issued')
    .where('target_type', '==', 'dependent')
    .get();

  const cache = {};
  // Process in chunks of 10 to avoid hammering Firestore
  const docs = snap.docs;
  for (let i = 0; i < docs.length; i += 10) {
    const chunk = docs.slice(i, i + 10);
    await Promise.all(
      chunk.map((doc) => syncCardToActiveCollection(doc.data(), doc.id, cache))
    );
  }

  return docs.length;
}

export {
  syncCardToActiveCollection,
  syncAllCardsForPrincipal,
  syncAllCardsForEstate,
  syncAllDependentCards,
};