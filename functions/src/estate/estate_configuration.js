import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { getStorage } from 'firebase-admin/storage';
import { P } from '../paths.js';

const db = () => getFirestore();

/**
 * Triggered when an estate document is updated.
 * Handles the downgrade from Automated Payments to Manual Payments.
 */
export const onEstateConfigUpdate = async (change, context) => {
  const before = change.before.data();
  const after = change.after.data();
  const estateId = context.params.estateId;
  const estateName = change.before.data().name;

  // Check if toggled off: was automated, now manual
  if (before.is_automated_payments === true && after.is_automated_payments === false) {
    console.log(`[Estate Config] Estate ${estateId} downgraded to Manual Payments. Initiating handover report and wiping plans.`);
    
    // 1. Gather all residents for this estate to wipe their plans
    const usersSnap = await db().collection('users')
      .where('estate_id', '==', estateId)
      .where('role', 'in', ['OWNER', 'TENANT', 'MEMBER'])
      .get();
      
    // 2. Query billing data to create the report
    const billingSnap = await db().collection(`estates/${estateId}/resident_billing`).get();
    
    let reportCsv = 'Resident ID,Billing Type,Status,Amount,Next Due Date,Last Payment Date\n';
    billingSnap.forEach(doc => {
      const data = doc.data();
      const residentId = data.resident_id || 'Unknown';
      const type = data.billing_type || 'Unknown';
      const status = data.status || 'Unknown';
      const amount = data.dues_amount || data.rent_amount || 0;
      const nextDue = data.next_due_date ? data.next_due_date.toDate().toISOString() : (data.next_rent_due_date ? data.next_rent_due_date.toDate().toISOString() : 'N/A');
      const lastPayment = data.last_payment_date ? data.last_payment_date.toDate().toISOString() : 'N/A';
      
      reportCsv += `${residentId},${type},${status},${amount},${nextDue},${lastPayment}\n`;
    });

    // 3. Save CSV to Firebase Storage (wrapped in try/catch so it doesn't block the downgrade)
    let reportUrl = '';
    try {
      const bucketName = process.env.GCLOUD_PROJECT ? `${process.env.GCLOUD_PROJECT}.appspot.com` : 'filter-2abf1.appspot.com';
      const bucket = getStorage().bucket(bucketName);
      const fileName = `handover_reports/${estateId}_${Date.now()}.csv`;
      const file = bucket.file(fileName);
      
      await file.save(reportCsv, { contentType: 'text/csv' });
      
      const [url] = await file.getSignedUrl({
        action: 'read',
        expires: Date.now() + 7 * 24 * 60 * 60 * 1000,
      });
      reportUrl = url;
    } catch (err) {
      console.error('[Estate Config] Failed to upload handover report:', err);
      reportUrl = 'Error generating report link. Please contact support.';
    }

    // 4. Send Notification to Estate Admins (MANAGER, SUPER_MANAGER)
    const adminsSnap = await db().collection('users')
      .where('estate_id', '==', estateId)
      .where('role', '==', 'MANAGER')
      .get();
      
    const adminTokens = [];
    adminsSnap.forEach(doc => {
      const data = doc.data();
      if (data.fcm_token) adminTokens.push(data.fcm_token);
      if (data.fcm_tokens && Array.isArray(data.fcm_tokens)) {
        adminTokens.push(...data.fcm_tokens);
      }
    });
    const uniqueTokens = [...new Set(adminTokens)];

    const title = 'Automated Payments Disabled';
    const body = 'Your estate has been switched to manual payments. A handover financial report has been generated.';
    const details = `You have successfully disabled automated payments. All resident active plans have been cleared.\n\nYou can download your final financial handover report here: ${reportUrl}`;
    
    // In-app notification
    const notifRef = db().collection(P.notifications(estateId)).doc();
    await notifRef.set({
      id: notifRef.id,
      title,
      details,
      target_uid: adminsSnap.docs.map(d => d.id),
      estate_id: estateId,
      created_date: FieldValue.serverTimestamp(),
      notification_type: 'notice',
      users_viewed: [],
      pinned_by: [],
      source: 'admin',
    });

    // Push notification
    if (uniqueTokens.length > 0) {
      await getMessaging().sendEachForMulticast({
        notification: { title, body },
        data: {
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
          notification_type: 'payment',
          url: reportUrl
        },
        tokens: uniqueTokens,
      });
    }

    // 5. Execute Downgrade: Wipe housingPlanId, nextDuesDate, nextRentDate from users
    // and delete the rent billing document to prevent ghost restrictions in manual mode.
    const batches = [db().batch()];
    let batchIndex = 0;
    let count = 0;

    const commitBatch = () => {
      if (count >= 450) {
        batches.push(db().batch());
        batchIndex++;
        count = 0;
      }
    };
    
    usersSnap.forEach(userDoc => {
      commitBatch();
      batches[batchIndex].update(userDoc.ref, {
        housing_plan_id: null,
        next_dues_date: null,
        next_rent_date: null
      });
      count++;
      
      commitBatch();
      const rentDocRef = db().collection(P.residentBilling(estateId)).doc(`${userDoc.id}_rent`);
      batches[batchIndex].delete(rentDocRef);
      count++;
    });

    // Cancel pending invoices (optional bills, generated invoices)
    // Assuming invoices are in `estates/${estateId}/invoices` where status == 'pending'
    const invoicesSnap = await db().collection(`estates/${estateId}/invoices`)
      .where('status', '==', 'pending')
      .get();
      
    invoicesSnap.forEach(invoiceDoc => {
      commitBatch();
      batches[batchIndex].update(invoiceDoc.ref, {
        status: 'cancelled',
        cancellation_reason: 'Automated payments disabled by admin'
      });
      count++;
    });

    // Commit all batches
    for (const b of batches) {
      await b.commit();
    }
    
    console.log(`[Estate Config] Handover complete. Processed ${usersSnap.size} users and ${invoicesSnap.size} pending invoices.`);
  }
};
