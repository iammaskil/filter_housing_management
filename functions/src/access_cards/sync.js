import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { isCardEligible } from './eligibility.js';

const db = () => getFirestore();

async function syncCardToActiveCollection(cardRequest, requestId) {
  const nfcUid = cardRequest.nfc_uid;
  if (!nfcUid) return;

  const activeRef = db().collection('active_cards').doc(nfcUid);
  const result = await isCardEligible(cardRequest, requestId);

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

async function syncAllCardsForPrincipal(principalId) {
  const snap = await db()
    .collection('card_requests')
    .where('principal_resident_id', '==', principalId)
    .where('status', '==', 'issued')
    .get();

  await Promise.all(
    snap.docs.map((doc) => syncCardToActiveCollection(doc.data(), doc.id))
  );
}

async function syncAllCardsForEstate(estateId) {
  const snap = await db()
    .collection('card_requests')
    .where('estate_id', '==', estateId)
    .where('status', '==', 'issued')
    .get();

  await Promise.all(
    snap.docs.map((doc) => syncCardToActiveCollection(doc.data(), doc.id))
  );
}

export {
  syncCardToActiveCollection,
  syncAllCardsForPrincipal,
  syncAllCardsForEstate,
};