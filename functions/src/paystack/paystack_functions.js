/**
* Paystack Cloud Functions
*
* Three exported functions:
*
*  1. verifyBankAccount         — HTTPS Callable
*     Verifies account number and bank code via Paystack API to fetch account name.
*
*  2. updateEstateBank          — HTTPS Callable
*     Creates a new Paystack subaccount and sets the subaccount code in the estate.
*
*  3. initializeEstatePayment — HTTPS Callable
*     Called by Flutter to get an access_code for the Paystack SDK.
*     Fetches the estate's subaccount code and calls /transaction/initialize.
*
*  4. paystackWebhook         — HTTPS Request (public URL, registered in Paystack dashboard)
*     Receives charge.success events from Paystack.
*     Verifies the HMAC-SHA512 signature, then updates Firestore.
*/

import { firestore as fsv1, https, https as httpsv1, runWith } from 'firebase-functions/v1';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import axios from 'axios';
import crypto from 'crypto';
import { P } from '../paths.js';
const db = () => getFirestore();

// ── Config ─────────────────────────────────────────────────────────────────────
// Keys are loaded from .env by Firebase CLI at deploy time.
const PAYSTACK_SECRET_KEY = process.env.PAYSTACK_SECRET_KEY;
const PAYSTACK_BASE = 'https://api.paystack.co';

// ── Helper: build Axios config ─────────────────────────────────────────────────
function paystackHeaders() {
  return {
    Authorization: `Bearer ${PAYSTACK_SECRET_KEY}`,
    'Content-Type': 'application/json',
  };
}

// ══════════════════════════════════════════════════════════════════════════════
// 1. verifyBankAccount (HTTPS Callable)
// ══════════════════════════════════════════════════════════════════════════════
export const verifyBankAccount = httpsv1.onCall(async (data, context) => {
  if (!context.auth) throw new httpsv1.HttpsError('unauthenticated', 'Must be logged in');

  const { account_number, bank_code } = data;

  try {
    const response = await axios.get(`${PAYSTACK_BASE}/bank/resolve`, {
      params: { account_number, bank_code },
      headers: paystackHeaders(),
    });

    return {
      verified: true,
      account_name: response.data.data.account_name,
    };
  } catch (error) {
    return { verified: false, error: error.response?.data?.message || 'Verification failed' };
  }
});


// ══════════════════════════════════════════════════════════════════════════════
// 2a. createEstateBank (HTTPS Callable) — First time setup
// ══════════════════════════════════════════════════════════════════════════════
export const createEstateBank = httpsv1.onCall(async (data, context) => {
  if (!context.auth) throw new httpsv1.HttpsError('unauthenticated', 'Must be logged in');

  const { estateId, account_number, bank_code, account_name } = data;
  const estateRef = db().collection('estates').doc(estateId);

  const estateDoc = await estateRef.get();
  const estateData = estateDoc.data();
  if (!estateData) throw new httpsv1.HttpsError('not-found', 'Estate not found');

  // Guard: don't create a second subaccount if one already exists
  if (estateData.paystack_subaccount_code && estateData.paystack_subaccount_active) {
    throw new httpsv1.HttpsError('already-exists', 'This estate already has a subaccount. Use updateEstateBank to change bank details.');
  }

  try {
    const createRes = await axios.post(`${PAYSTACK_BASE}/subaccount`, {
      business_name: estateData.name || 'Estate',
      settlement_bank: bank_code,
      account_number: account_number,
      percentage_charge: 0,
      description: `Subaccount for ${estateData.name}`,
      primary_contact_name: account_name,
      primary_contact_email: estateData.email || null,
      metadata: { firebase_estate_id: estateId },
    }, { headers: paystackHeaders() });

    const subaccountCode = createRes.data.data.subaccount_code;

    await estateRef.set({
      paystack_subaccount_code: subaccountCode,
      account_number,
      account_name,
      bank_code,
      paystack_subaccount_active: true,
      paystack_setup_failed: false,
      paystack_error_message: FieldValue.delete(),
    }, { merge: true });

    return { subaccount_code: subaccountCode, action: 'created' };

  } catch (error) {
    const msg = error.response?.data?.message || error.message;
    console.error(`[Paystack] Failed to create subaccount for estate ${estateId}:`, msg);

    await estateRef.set({
      paystack_setup_failed: true,
      paystack_error_message: msg,
    }, { merge: true });

    throw new httpsv1.HttpsError('internal', `Paystack Error: ${msg}`);
  }
});

// ══════════════════════════════════════════════════════════════════════════════
// 2b. updateEstateBank (HTTPS Callable) — Change bank details on existing subaccount
// ══════════════════════════════════════════════════════════════════════════════
export const updateEstateBank = httpsv1.onCall(async (data, context) => {
  if (!context.auth) throw new httpsv1.HttpsError('unauthenticated', 'Must be logged in');

  const { estateId, account_number, bank_code, account_name } = data;
  const estateRef = db().collection('estates').doc(estateId);

  const estateDoc = await estateRef.get();
  const estateData = estateDoc.data();
  if (!estateData) throw new httpsv1.HttpsError('not-found', 'Estate not found');

  const subaccountCode = estateData.paystack_subaccount_code;
  if (!subaccountCode) {
    throw new httpsv1.HttpsError('failed-precondition', 'No subaccount found. Use createEstateBank first.');
  }

  try {
    await axios.put(`${PAYSTACK_BASE}/subaccount/${subaccountCode}`, {
      business_name: estateData.name || 'Estate',
      settlement_bank: bank_code,
      account_number: account_number,
      percentage_charge: 0,
      description: `Subaccount for ${estateData.name}`,
      primary_contact_name: account_name,
      primary_contact_email: estateData.email || null,
    }, { headers: paystackHeaders() });

    // Subaccount code stays the same after an update, no need to change it in Firestore
    await estateRef.set({
      account_number,
      account_name,
      bank_code,
      paystack_subaccount_active: true,
      paystack_setup_failed: false,
      paystack_error_message: FieldValue.delete(),
    }, { merge: true });

    return { subaccount_code: subaccountCode, action: 'updated' };

  } catch (error) {
    const msg = error.response?.data?.message || error.message;
    console.error(`[Paystack] Failed to update subaccount for estate ${estateId}:`, msg);

    await estateRef.set({
      paystack_setup_failed: true,
      paystack_error_message: msg,
    }, { merge: true });

    throw new httpsv1.HttpsError('internal', `Paystack Error: ${msg}`);
  }
});

// ══════════════════════════════════════════════════════════════════════════════
// 3. initializeEstatePayment  (HTTPS Callable — called by Flutter)
// ══════════════════════════════════════════════════════════════════════════════

export const initializeEstatePayment = httpsv1.onCall(async (data, context) => {
  // Require auth
  if (!context.auth) {
    throw new httpsv1.HttpsError('unauthenticated', 'You must be signed in to make a payment.');
  }

  const { estateId, residentId, amount, paymentType, description, billId, monthsPaid, includesOneTimeBill, residentName, residentAddress } = data;

  if (!estateId || !residentId || !amount || amount <= 0) {
    throw new httpsv1.HttpsError('invalid-argument', 'estateId, residentId, and a positive amount are required.');
  }

  // Fetch estate document to get subaccount code
  const estateDoc = await db().collection('estates').doc(estateId).get();
  if (!estateDoc.exists) {
    throw new httpsv1.HttpsError('not-found', 'Estate not found.');
  }

  const estate = estateDoc.data();
  const subaccountCode = estate.paystack_subaccount_code;

  if (!subaccountCode || !estate.paystack_subaccount_active) {
    throw new httpsv1.HttpsError(
      'failed-precondition',
      'This estate has not set up payments yet. Please contact the estate administrator.'
    );
  }

  const email = context.auth.token.email;
  if (!email) {
    throw new httpsv1.HttpsError('failed-precondition', 'Your account must have an email address to make payments.');
  }

  try {
    const response = await axios.post(
      `${PAYSTACK_BASE}/transaction/initialize`,
      {
        email,
        amount: amount * 100,   // Convert naira → kobo
        subaccount: subaccountCode,
        currency: 'NGN',
        callback_url: 'https://standard.paystack.co/close',
        metadata: {
          cancel_action: 'https://standard.paystack.co/cancel',
          firebase_estate_id: estateId,
          firebase_resident_id: residentId,
          paid_by_uid: context.auth.uid,
          payment_type: paymentType || 'dues',
          payment_description: description || 'Estate Payment',
          firebase_bill_id: billId || null,
          months_paid: monthsPaid || null,
          includes_one_time_bill: includesOneTimeBill || false,
          resident_name: residentName || 'Resident',
          resident_address: residentAddress || '',
        },
      },
      { headers: paystackHeaders() }
    );

    const { authorization_url, access_code, reference } = response.data.data;

    console.log(`[Paystack] Payment initialized for resident ${residentId} in estate ${estateId}: ${reference}`);

    return { authorization_url, access_code, reference };
  } catch (error) {
    const msg = error.response?.data?.message || error.message;
    console.error('[Paystack] Payment initialization failed:', msg);
    throw new httpsv1.HttpsError('internal', 'Unable to start payment process. Please try again.');
  }
});

// ══════════════════════════════════════════════════════════════════════════════
// 4. listPaystackBanks  (HTTPS Callable — called by Flutter to populate bank picker)
// ══════════════════════════════════════════════════════════════════════════════
//
// Fetches an up-to-date list of Nigerian banks from the Paystack API and caches
// the result in Firestore for 24 hours to avoid redundant API calls.

export const listPaystackBanks = httpsv1.onCall(async (_data, context) => {
  if (!context.auth) {
    throw new httpsv1.HttpsError('unauthenticated', 'You must be signed in.');
  }

  const CACHE_DOC = '_cache/paystack_banks';
  const CACHE_TTL_MS = 24 * 60 * 60 * 1000; // 24 hours

  // ── Try cache first ───────────────────────────────────────────────────────
  try {
    const cacheDoc = await db().doc(CACHE_DOC).get();
    if (cacheDoc.exists) {
      const { banks, cachedAt } = cacheDoc.data();
      const age = Date.now() - cachedAt;
      if (age < CACHE_TTL_MS && Array.isArray(banks) && banks.length > 0) {
        console.log(`[Paystack] Returning ${banks.length} banks from cache (age: ${Math.round(age / 60000)}m)`);
        return { banks };
      }
    }
  } catch (e) {
    console.warn('[Paystack] Cache read failed, fetching live:', e.message);
  }

  // ── Fetch from Paystack ───────────────────────────────────────────────────
  try {
    const response = await axios.get(
      `${PAYSTACK_BASE}/bank`,
      {
        params: { country: 'nigeria', per_page: 200, use_cursor: false },
        headers: paystackHeaders(),
      }
    );

    const rawBanks = response.data.data || [];

    // Only include banks that support transfers (needed for subaccounts)
    const banks = rawBanks
      .filter(b => b.active && !b.is_deleted && b.supports_transfer)
      .map(b => ({ name: b.name, code: b.code }))
      .sort((a, b) => a.name.localeCompare(b.name));

    console.log(`[Paystack] Fetched ${banks.length} banks from API`);

    // Write to cache (best-effort, don't fail if cache write fails)
    db().doc(CACHE_DOC).set({ banks, cachedAt: Date.now() }).catch(e => {
      console.warn('[Paystack] Cache write failed:', e.message);
    });

    return { banks };
  } catch (error) {
    const msg = error.response?.data?.message || error.message;
    console.error('[Paystack] Failed to fetch bank list:', msg);
    throw new httpsv1.HttpsError('internal', 'Unable to load bank list. Please try again.');
  }
});

// ══════════════════════════════════════════════════════════════════════════════
// 4. paystackWebhook  (HTTPS Request — registered as webhook URL in Paystack)
// ══════════════════════════════════════════════════════════════════════════════

export const paystackWebhook = runWith({ rawBody: true })
  .https.onRequest(async (req, res) => {
    try {
      // ── Step 1: Use req.rawBody instead of JSON.stringify(req.body) ──────
      const hash = crypto
        .createHmac('sha512', PAYSTACK_SECRET_KEY)
        .update(req.rawBody)
        .digest('hex');

      if (hash !== req.headers['x-paystack-signature']) {
        console.warn('[Paystack Webhook] Invalid signature — possible spoofed request.');
        return res.status(401).send('Unauthorized');
      }

      const event = req.body;
      console.log(`[Paystack Webhook] Received event: ${event.event}`);

      // ── Step 2: Handle charge.success ────────────────────────────────────────
      if (event.event === 'charge.success') {
        const tx = event.data;
        const meta = tx.metadata || {};
        const estateId = meta.firebase_estate_id;
        const residentId = meta.firebase_resident_id;
        const paidByUid = meta.paid_by_uid;
        const paymentType = meta.payment_type || 'dues';
        const amount = tx.amount / 100;   // kobo → naira
        const reference = tx.reference;

        const batch = db().batch();

        // a) Write global payment audit record (idempotent via set+merge)
        const paymentRef = db().collection(P.payments()).doc(reference);
        batch.set(paymentRef, {
          estateId,
          residentId,
          paidByUid,
          amount,
          reference,
          paymentType,
          status: 'success',
          paidAt: FieldValue.serverTimestamp(),
          paystackResponse: tx,   // full raw data for audit
        }, { merge: true });

        // b) Route state update based on payment type
        if (estateId && residentId) {
          if (paymentType === 'dues') {
            // Update resident_payments
            const residentPaymentRef = db()
              .collection('estates')
              .doc(estateId)
              .collection('resident_billing')
              .doc(`${residentId}_dues`);

            const docSnap = await residentPaymentRef.get();
            const docData = docSnap.exists ? docSnap.data() : {};

            // ── Billing frequency → months to advance ──────────────────────────
            // Read billing_frequency stored on the resident doc (set during plan transition).
            // Fall back to monthly (1) if missing. This ensures quarterly/annual plans
            // advance by the correct number of months — NOT just "1 month".
            const freqMap = {
              monthly: 1,
              biMonthly: 2,
              quarterly: 3,
              semiAnnually: 6,
              annually: 12,
            };
            const billingFreq = docData.billing_frequency || 'monthly';
            const freqMonths = freqMap[billingFreq] ?? 1;

            // ── Advance next_due_date by billing frequency ─────────────────────
            // Base date is the CURRENT next_due_date (which may already have been
            // advanced by applyPlanTransition for credit-covered cycles).
            const baseDate = docData.next_due_date ? docData.next_due_date.toDate() : new Date();
            const newDueDate = new Date(baseDate);
            newDueDate.setMonth(baseDate.getMonth() + freqMonths);

            // ── Fetch grace period from housing plan ──────────────────────────
            // grace_period_days must be persisted on the resident_payments doc so
            // computePaymentRestriction() in the backend card eligibility check
            // can read it without an extra Firestore lookup per card scan.
            let gracePeriodDays = docData.grace_period_days ?? null; // keep existing if no plan
            const housingPlanId = docData.housing_plan_id ?? null;
            if (housingPlanId) {
              try {
                const planDoc = await db()
                  .doc(P.housingPlan(estateId, housingPlanId))
                  .get();
                if (planDoc.exists) {
                  gracePeriodDays = planDoc.data().dues_grace_period_days ?? gracePeriodDays ?? 7;
                }
              } catch (planErr) {
                console.warn(`[Paystack Webhook] Could not fetch housing plan ${housingPlanId}:`, planErr);
              }
            }

            // ── Build update payload ───────────────────────────────────────────
            const updateData = {
              status: 'active',
              last_payment_date: FieldValue.serverTimestamp(),
              last_payment_amount: amount,
              last_transaction_ref: reference,
              // Advance the cycle
              next_due_date: newDueDate,
              // Track cycle start for future pro-rata calculations:
              // the old next_due_date becomes the new cycle start date.
              current_cycle_start_date: baseDate,
              updated_at: FieldValue.serverTimestamp(),
              // ── Clear pro-rata credit after it has been consumed ─────────────
              // The Flutter app already subtracted the credit from the amount sent
              // to Paystack. This payment clears the remaining credit so the banner
              // disappears and is not applied again on future payment cycles.
              prorata_credit_remaining: 0,
              prorata_credit_applied: true,
              // ── Persist grace period for backend card eligibility checks ──────
              // computePaymentRestriction() reads this field directly from the doc.
              ...(gracePeriodDays !== null && { grace_period_days: gracePeriodDays }),
            };


            if (meta.includes_one_time_bill === true || meta.includes_one_time_bill === 'true') {
              updateData.one_time_bill_paid = true;
            }

            // ── Handle Pending Plan Update ────────────────────────────────────
            const pendingPlanId = docData.pending_plan_update;
            if (pendingPlanId && newDueDate > new Date()) {
              try {
                const planDoc = await db()
                  .doc(P.housingPlan(estateId, pendingPlanId))
                  .get();
                if (planDoc.exists) {
                  const pData = planDoc.data();
                  updateData.billing_frequency = pData.dues_frequency || 'monthly';
                  updateData.grace_period_days = pData.dues_grace_period_days || 7;
                  updateData.dues_amount = pData.dues_amount;
                  updateData.housing_plan_id = pendingPlanId;
                  updateData.pending_plan_update = FieldValue.delete();
                }
              } catch(e) {
                console.error(`[Paystack Webhook] Error applying pending plan update for resident ${residentId}:`, e);
              }
            }

            batch.set(residentPaymentRef, updateData, { merge: true });

            // ── Propagate status to unit members ──────────────────────────────
            // Members share the principal's billing plan; mark them active too.
            const memberIds = docData.unit_members || [];
            for (const memberId of memberIds) {
              const memberRef = db()
                .collection('estates')
                .doc(estateId)
                .collection('resident_billing')
                .doc(`${memberId}_dues`);
              batch.set(memberRef, {
                status: 'active',
                next_due_date: newDueDate,
                updated_at: FieldValue.serverTimestamp(),
              }, { merge: true });
            }

          } else if (paymentType === 'rent') {
            // Update resident_rent
            const residentRentRef = db()
              .collection('estates')
              .doc(estateId)
              .collection('resident_billing')
              .doc(`${residentId}_rent`);

            const docSnap = await residentRentRef.get();
            const docData = docSnap.exists ? docSnap.data() : {};
            let baseDate = new Date();
            // Read from next_rent_due_date (primary field used by Flutter RentRepository)
            if (docData.next_rent_due_date) {
              baseDate = docData.next_rent_due_date.toDate();
            } else if (docData.next_due_date) {
              baseDate = docData.next_due_date.toDate();
            }

            const monthsPaid = meta.months_paid ? parseInt(meta.months_paid, 10) : 1;
            const newDueDate = new Date(baseDate);
            newDueDate.setMonth(baseDate.getMonth() + monthsPaid);

            const updateData = {
              status: 'active',
              last_payment_date: FieldValue.serverTimestamp(),
              last_payment_amount: amount,
              last_transaction_ref: reference,
              next_rent_due_date: newDueDate,   // ✅ correct field name matching Flutter RentRepository
              updated_at: FieldValue.serverTimestamp(),
              prorata_credit_remaining: 0,
              prorata_credit_applied: true,
            };

            const pendingPlanId = docData.pending_plan_update;
            if (pendingPlanId && newDueDate > new Date()) {
              try {
                const planDoc = await db()
                  .doc(P.housingPlan(estateId, pendingPlanId))
                  .get();
                if (planDoc.exists) {
                  const pData = planDoc.data();
                  updateData.billing_frequency = pData.rent_frequency || 'monthly';
                  updateData.grace_period_days = pData.rent_grace_period_days || 7;
                  updateData.rent_amount = pData.rent_amount;
                  updateData.housing_plan_id = pendingPlanId;
                  updateData.pending_plan_update = FieldValue.delete();
                }
              } catch(e) {
                console.error(`[Paystack Webhook] Error applying pending plan update for rent for resident ${residentId}:`, e);
              }
            }

            batch.set(residentRentRef, updateData, { merge: true });

          } else if (paymentType === 'bill') {
            // Update one_time_bills
            const billId = meta.firebase_bill_id;
            if (billId) {
              const billRef = db()
                .collection('estates')
                .doc(estateId)
                .collection('one_time_bills')
                .doc(billId);

              batch.update(billRef, {
                paid_by_resident_ids: FieldValue.arrayUnion(residentId),
              });

              // Also sync matching card_requests if this bill is for an access card
              const cardReqsSnap = await db()
                .collection('estates')
                .doc(estateId)
                .collection('card_requests')
                .where('bill_id', '==', billId)
                .get();

              for (const doc of cardReqsSnap.docs) {
                const reqData = doc.data();
                if (reqData.status === 'expired') {
                  console.warn(`[Paystack Webhook] Ignored payment for expired card request ${doc.id}`);
                  continue;
                }
                
                batch.update(doc.ref, {
                  status: 'paid',
                  payment_status: 'paid',
                  expires_at: null,
                });
              }
            }
          }

          // c) Write transaction to estate's payment_transactions
          const txRef = db().collection('estates').doc(estateId).collection('payment_transactions').doc(reference);
          let txType = 'other';
          if (paymentType === 'dues') txType = 'dues';
          else if (paymentType === 'rent') txType = 'rent';
          else if (paymentType === 'bill') txType = 'oneTimeBill';

          // Build a rich, human-readable period description
          let periodDesc = 'One-Time';
          if (meta.months_paid) {
            const m = parseInt(meta.months_paid, 10);
            periodDesc = m === 1 ? '1 Month' : `${m} Months`;
          }

          // Build a rich, contextual description (like an OPay/bank receipt)
          let richDescription;
          if (paymentType === 'dues') {
            const m = meta.months_paid ? parseInt(meta.months_paid, 10) : 1;
            const mLabel = m === 1 ? '1 Month' : `${m} Months`;
            richDescription = meta.includes_one_time_bill === true || meta.includes_one_time_bill === 'true'
              ? `Estate Dues — ${mLabel} + One-Time Bill`
              : `Estate Dues — ${mLabel}`;
          } else if (paymentType === 'rent') {
            const m = meta.months_paid ? parseInt(meta.months_paid, 10) : 1;
            const mLabel = m === 1 ? '1 Month' : `${m} Months`;
            richDescription = `Rent Payment — ${mLabel}`;
          } else if (paymentType === 'bill') {
            // Use the bill title passed as payment_description
            richDescription = meta.payment_description || 'Bill Payment';
          } else {
            richDescription = meta.payment_description || 'Estate Payment';
          }

          const txData = {
            resident_id: residentId || '',
            resident_name: meta.resident_name || 'Resident',
            resident_address: meta.resident_address || '',
            estate_id: estateId,
            amount: amount,
            type: txType,
            description: richDescription,
            period_description: periodDesc,
            payment_date: FieldValue.serverTimestamp(),
            payment_method: 'Paystack',
            reference: reference,
            status: 'success',
          };
          if (meta.firebase_bill_id) {
            txData.bill_id = meta.firebase_bill_id;
          }
          batch.set(txRef, txData, { merge: true });
        }

        await batch.commit();
        console.log(`[Paystack Webhook] ✅ Payment ${reference} processed — estate: ${estateId}, resident: ${residentId}, amount: ₦${amount}`);
      }

      // Always respond 200 — prevents Paystack from retrying
      return res.status(200).send('OK');
    } catch (error) {
      console.error('[Paystack Webhook] Error processing webhook:', error);
      // Still return 200 to prevent Paystack retry loops; error is logged for investigation
      return res.status(200).send('OK but error logged');
    }
  });
  
// ══════════════════════════════════════════════════════════════════════════════
// 5. verifyPaystackReference  (HTTPS Callable — called by Admin/Estate App)
// ══════════════════════════════════════════════════════════════════════════════

export const verifyPaystackReference = httpsv1.onCall(async (data, context) => {
  // Require auth and admin/estate manager role
  if (!context.auth) {
    throw new httpsv1.HttpsError('unauthenticated', 'You must be signed in.');
  }

  const { reference } = data;
  if (!reference) {
    throw new httpsv1.HttpsError('invalid-argument', 'Reference is required.');
  }

  try {
    const response = await axios.get(
      `${PAYSTACK_BASE}/transaction/verify/${reference}`,
      { headers: paystackHeaders() }
    );

    const txData = response.data.data;
    
    // Check if the user is authorized for this estate
    const estateId = txData.metadata?.firebase_estate_id;
    if (estateId) {
       const userDoc = await db().collection('users').doc(context.auth.uid).get();
       const userData = userDoc.data();
       if (userData?.role !== 'estate' || userData?.estate_id !== estateId) {
         // Return basic safe data if they aren't the manager for this estate
         return {
           status: txData.status,
           amount: txData.amount / 100,
           message: txData.message,
           gateway_response: txData.gateway_response,
         };
       }
    }

    return {
      status: txData.status,
      amount: txData.amount / 100,
      message: txData.message,
      gateway_response: txData.gateway_response,
      channel: txData.channel,
      currency: txData.currency,
      metadata: txData.metadata,
      customer_email: txData.customer?.email,
      paid_at: txData.paidAt,
    };
  } catch (error) {
    const msg = error.response?.data?.message || error.message;
    console.error(`[Paystack] Verification failed for ref ${reference}:`, msg);
    throw new httpsv1.HttpsError('internal', `Unable to verify transaction: ${msg}`);
  }
});
