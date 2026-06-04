import { firestore } from 'firebase-functions/v1';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { P } from '../paths.js';

const db = () => getFirestore();

/**
 * Triggered when a FinancialApproval document is created.
 *
 * Auto-approve logic: if amount <= autoApproveThreshold AND no committee
 * required, the system auto-approves and generates a work order immediately.
 * Otherwise, all assigned Financial Secretaries are notified.
 *
 * The auto-approve threshold is read from the estate document
 * (features.fm_auto_approve_threshold) with a default of 20,000.
 */
export const onFinancialApprovalCreated = firestore
  .document('estates/{estateId}/financial_approvals/{approvalId}')
  .onCreate(async (snap, context) => {
    const data = snap.data();
    const { estateId, approvalId } = context.params;

    // Read threshold from estate config (admin-configurable)
    const estateSnap = await db().collection('estates').doc(estateId).get();
    const estateData = estateSnap.data() || {};
    const threshold = estateData.features?.fm_auto_approve_threshold ?? 20000;

    const promises = [];

    // Audit: log creation
    const auditRef = db().collection(P.auditLogs(estateId)).doc();
    promises.push(auditRef.set({
      id: auditRef.id,
      estate_id: estateId,
      entity_id: approvalId,
      entity_type: 'FinancialApproval',
      action: 'created',
      performed_by: data.requested_by || 'system',
      performed_at: FieldValue.serverTimestamp(),
      previous_state: null,
      new_state: data,
    }));

    if (data.amount <= threshold && data.requires_committee !== true) {
      // ── Auto-approve ──────────────────────────────────────────────────────
      promises.push(snap.ref.update({
        status: 'Approved',
        approved_by: 'system_auto',
        decided_at: FieldValue.serverTimestamp(),
      }));

      if (data.ticket_id) {
        promises.push(
          db().collection(P.complaints(estateId)).doc(data.ticket_id).update({
            status: 'Approved',
            financial_approval_id: approvalId,
            updated_at: FieldValue.serverTimestamp(),
          })
        );
      }

      // Generate work order
      const woRef = db().collection(P.workOrders(estateId)).doc();
      promises.push(woRef.set({
        id: woRef.id,
        complaint_id: data.ticket_id || null,
        estate_id: estateId,
        technician_id: data.requested_by,
        financial_approval_id: approvalId,
        status: 'Pending',
        created_at: FieldValue.serverTimestamp(),
      }));

      // Notify technician
      const techNotifRef = db().collection(P.notifications(estateId)).doc();
      promises.push(techNotifRef.set({
        id: techNotifRef.id,
        title: 'Quotation Auto-Approved',
        message: `Your quotation of ${data.amount} has been automatically approved. A work order has been generated.`,
        user_id: data.requested_by,
        created_at: FieldValue.serverTimestamp(),
        type: 'financial_approval',
        read: false,
      }));

    } else {
      // ── Manual approval required — notify all assigned Financial Secretaries
      const fsQuery = await db()
        .collection('users')
        .where('user_type', '==', 'financial_secretary')
        .where('assigned_estate_ids', 'array-contains', estateId)
        .get();

      if (data.ticket_id) {
        promises.push(
          db().collection(P.complaints(estateId)).doc(data.ticket_id).update({
            status: 'Pending Approval',
            financial_approval_id: approvalId,
            updated_at: FieldValue.serverTimestamp(),
          })
        );
      }

      fsQuery.forEach(doc => {
        const notifRef = db().collection(P.notifications(estateId)).doc();
        promises.push(notifRef.set({
          id: notifRef.id,
          title: 'Financial Approval Required',
          message: `A quotation for ${data.amount} NGN on ticket "${data.description || approvalId}" requires your approval.`,
          user_id: doc.id,
          created_at: FieldValue.serverTimestamp(),
          type: 'financial_approval',
          read: false,
          approval_id: approvalId,
        }));
      });

      if (fsQuery.empty) {
        console.warn(`[FM] No Financial Secretary found for estate ${estateId}. Approval ${approvalId} is pending with no FS notified.`);
      }
    }

    return Promise.all(promises);
  });

/**
 * Triggered when a FinancialApproval is updated (FS makes a decision).
 */
export const onFinancialApprovalUpdated = firestore
  .document('estates/{estateId}/financial_approvals/{approvalId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const { estateId, approvalId } = context.params;

    if (before.status === after.status) return null;

    const promises = [];

    // Audit
    const auditRef = db().collection(P.auditLogs(estateId)).doc();
    promises.push(auditRef.set({
      id: auditRef.id,
      estate_id: estateId,
      entity_id: approvalId,
      entity_type: 'FinancialApproval',
      action: 'status_changed',
      performed_by: after.approved_by || 'system',
      performed_at: FieldValue.serverTimestamp(),
      previous_state: { status: before.status },
      new_state: { status: after.status },
    }));

    if (after.status === 'Approved') {
      if (after.ticket_id) {
        promises.push(
          db().collection(P.complaints(estateId)).doc(after.ticket_id).update({
            status: 'Approved',
            updated_at: FieldValue.serverTimestamp(),
          })
        );
      }

      // Generate work order
      const woRef = db().collection(P.workOrders(estateId)).doc();
      promises.push(woRef.set({
        id: woRef.id,
        complaint_id: after.ticket_id || null,
        estate_id: estateId,
        technician_id: after.requested_by,
        financial_approval_id: approvalId,
        status: 'Pending',
        created_at: FieldValue.serverTimestamp(),
      }));

      // Notify technician
      const techNotifRef = db().collection(P.notifications(estateId)).doc();
      promises.push(techNotifRef.set({
        id: techNotifRef.id,
        title: 'Quotation Approved',
        message: 'Your quotation has been approved by the Financial Secretary. A work order has been generated — proceed with the work.',
        user_id: after.requested_by,
        created_at: FieldValue.serverTimestamp(),
        type: 'financial_approval',
        read: false,
        approval_id: approvalId,
      }));

    } else if (after.status === 'Rejected') {
      if (after.ticket_id) {
        promises.push(
          db().collection(P.complaints(estateId)).doc(after.ticket_id).update({
            status: 'Cancelled',
            updated_at: FieldValue.serverTimestamp(),
          })
        );
      }

      // Notify technician
      const rejNotifRef = db().collection(P.notifications(estateId)).doc();
      promises.push(rejNotifRef.set({
        id: rejNotifRef.id,
        title: 'Quotation Rejected',
        message: `Your quotation was rejected. Reason: ${after.rejection_reason || 'No reason provided'}.`,
        user_id: after.requested_by,
        created_at: FieldValue.serverTimestamp(),
        type: 'financial_approval',
        read: false,
        approval_id: approvalId,
      }));
    }

    return Promise.all(promises);
  });
