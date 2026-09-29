'use strict';
/**
 * migrate_billing_collections.js
 * Migrates:
 *   estates/{eId}/resident_payments/{uid}  →  estates/{eId}/resident_billing/{uid}_dues
 *   estates/{eId}/resident_rent/{uid}       →  estates/{eId}/resident_billing/{uid}_rent
 *
 * Usage:
 *   node migrate_billing_collections.js            # live run
 *   node migrate_billing_collections.js --dry-run  # preview only
 *   node migrate_billing_collections.js --estate <eId>  # single estate
 */

const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore }        = require('firebase-admin/firestore');
const path                    = require('path');
const fs                      = require('fs');

const KEY_PATH   = path.join('C:/Workspace/Filter Apps/migration', 'serviceAccountKey.json');
const DRY_RUN    = process.argv.includes('--dry-run');
const ESTATE_IDX = process.argv.indexOf('--estate');
const ESTATE_ARG = ESTATE_IDX !== -1 ? process.argv[ESTATE_IDX + 1] : null;

if (!fs.existsSync(KEY_PATH)) {
  console.error('serviceAccountKey.json not found at:', KEY_PATH);
  process.exit(1);
}

initializeApp({ credential: cert(require(KEY_PATH)) });
const db = getFirestore();

const stats = { migrated_dues: 0, migrated_rent: 0, skipped: 0, errors: 0 };

async function migrateEstate(estateId) {
  const estateRef   = db.collection('estates').doc(estateId);
  const billingColl = estateRef.collection('resident_billing');
  console.log('\nEstate: ' + estateId);

  // 1. resident_payments -> resident_billing/{uid}_dues
  const paySnap = await estateRef.collection('resident_payments').get();
  console.log('  resident_payments: ' + paySnap.size + ' docs');
  let batch = db.batch(); let batchCount = 0; let count = 0;
  for (const doc of paySnap.docs) {
    const destRef  = billingColl.doc(doc.id + '_dues');
    const existing = await destRef.get();
    if (existing.exists) { stats.skipped++; continue; }
    const data = Object.assign({}, doc.data(), { billing_type: 'dues' });
    if (!DRY_RUN) batch.set(destRef, data);
    else console.log('  [DRY] would write: ' + billingColl.path + '/' + doc.id + '_dues');
    count++; stats.migrated_dues++; batchCount++;
    if (batchCount === 400) { if (!DRY_RUN) await batch.commit(); batch = db.batch(); batchCount = 0; }
  }
  if (batchCount > 0 && !DRY_RUN) await batch.commit();
  console.log('  dues migrated: ' + count);

  // 2. resident_rent -> resident_billing/{uid}_rent
  const rentSnap = await estateRef.collection('resident_rent').get();
  console.log('  resident_rent: ' + rentSnap.size + ' docs');
  batch = db.batch(); batchCount = 0; count = 0;
  for (const doc of rentSnap.docs) {
    const destRef  = billingColl.doc(doc.id + '_rent');
    const existing = await destRef.get();
    if (existing.exists) { stats.skipped++; continue; }
    const data = Object.assign({}, doc.data(), { billing_type: 'rent' });
    if (!DRY_RUN) batch.set(destRef, data);
    else console.log('  [DRY] would write: ' + billingColl.path + '/' + doc.id + '_rent');
    count++; stats.migrated_rent++; batchCount++;
    if (batchCount === 400) { if (!DRY_RUN) await batch.commit(); batch = db.batch(); batchCount = 0; }
  }
  if (batchCount > 0 && !DRY_RUN) await batch.commit();
  console.log('  rent migrated: ' + count);
}

async function main() {
  console.log('=== Filter Billing Migration ===');
  console.log('Mode: ' + (DRY_RUN ? 'DRY RUN' : 'LIVE'));
  const startTime = Date.now();
  let estateIds;
  if (ESTATE_ARG) {
    estateIds = [ESTATE_ARG];
  } else {
    const snap = await db.collection('estates').get();
    estateIds  = snap.docs.map((d) => d.id);
    console.log('Found ' + estateIds.length + ' estate(s)');
  }
  for (const eId of estateIds) {
    try { await migrateEstate(eId); }
    catch (err) { console.error('Error on estate ' + eId + ':', err.message); stats.errors++; }
  }
  console.log('\n=== Done ===');
  console.log('Dues migrated:  ' + stats.migrated_dues);
  console.log('Rent migrated:  ' + stats.migrated_rent);
  console.log('Already done:   ' + stats.skipped);
  console.log('Errors:         ' + stats.errors);
  console.log('Time:           ' + ((Date.now() - startTime)/1000).toFixed(1) + 's');
  if (DRY_RUN) console.log('\nDRY RUN complete - no data was written.');
}

main().catch((err) => { console.error('Fatal:', err); process.exit(1); });
