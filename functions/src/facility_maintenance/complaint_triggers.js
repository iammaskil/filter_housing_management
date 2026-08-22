import { firestore } from 'firebase-functions/v1';
import { pubsub } from 'firebase-functions/v1';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { P } from '../paths.js';

const db = () => getFirestore();

/**
 * Triggered when a Facility Maintenance complaint is updated.
 * - Logs status transitions to the audit trail.
 * - Notifies the resident on status changes.
 * - Tracks technician busy state (currentTicketId / currentEstateId) in the
 *   global /users collection and the estate-scoped technicians fan-out.
 * - Sends a "Pending Sign-off" notification so residents know to confirm.
 */
export const onComplaintUpdated = firestore
  .document('estates/{estateId}/complaints/{complaintId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const { estateId, complaintId } = context.params;

    // Guard: FM must be ON for this estate
    const estateSnap = await db().collection('estates').doc(estateId).get();
    if (!estateSnap.exists) return null;
    const features = estateSnap.data().features || {};
    if (features.facilityManagement !== true) return null;

    // Only process FM tickets
    if (after.is_facility_maintenance !== true) return null;

    const promises = [];

    // ── 1. Status transition audit + notifications ──────────────────────────
    if (before.status !== after.status) {
      // Audit
      const auditRef = db().collection(P.auditLogs(estateId)).doc();
      promises.push(auditRef.set({
        id: auditRef.id,
        estate_id: estateId,
        entity_id: complaintId,
        entity_type: 'Ticket',
        action: 'status_changed',
        performed_by: after.updated_by || 'system',
        performed_at: FieldValue.serverTimestamp(),
        previous_state: { status: before.status },
        new_state: { status: after.status },
      }));

      // Resident notification — map status to a human message
      const userId = after.user_id;
      if (userId) {
        let title = 'Ticket Update';
        let message = `Your ticket status has changed to: ${after.status}.`;

        if (after.status === 'Assigned') {
          message = `A technician has been assigned to your ticket: "${after.subject_of_matter}".`;
        } else if (after.status === 'In Progress') {
          message = `Work has started on your ticket: "${after.subject_of_matter}".`;
        } else if (after.status === 'Pending Sign-off') {
          title = 'Confirm Completion';
          message = `Work on your ticket "${after.subject_of_matter}" has been completed. Please open the app and confirm.`;
        } else if (after.status === 'Completed') {
          message = `Your ticket "${after.subject_of_matter}" has been marked complete. Thank you!`;
        } else if (after.status === 'Cancelled') {
          message = `Your ticket "${after.subject_of_matter}" has been cancelled.`;
        }

        const notifRef = db().collection(P.notifications(estateId)).doc();
        promises.push(notifRef.set({
          id: notifRef.id,
          title,
          details: message,
          target_uid: [userId],
          estate_id: estateId,
          created_date: FieldValue.serverTimestamp(),
          notification_type: 'complaint',
          notification_target: 'resident',
          users_viewed: [],
          complaint_id: complaintId,
          source: 'estate',
          general: false,
        }));
      }
    }

    // ── 2. Technician reassignment — clear former technician busy state ────
    if (before.assigned_technician_id &&
        before.assigned_technician_id !== after.assigned_technician_id) {
      const formerTechId = before.assigned_technician_id;

      // Clear global /users mirror
      promises.push(
        db().collection('users').doc(formerTechId).set(
          { current_ticket_id: null, current_estate_id: null },
          { merge: true }
        ).catch(err => console.error('[FM] Failed to clear former tech in /users:', err))
      );

      // Clear estate-scoped fan-out
      promises.push(
        db().collection(P.technicians(estateId)).doc(formerTechId).set(
          { current_ticket_id: null, current_estate_id: null },
          { merge: true }
        ).catch(err => console.error('[FM] Failed to clear former tech in technicians fan-out:', err))
      );
    }

    // ── 2. Technician assignment — mark technician as busy ──────────────────
    if (after.assigned_technician_id &&
        before.assigned_technician_id !== after.assigned_technician_id) {
      const techId = after.assigned_technician_id;

      // Update global /users mirror
      promises.push(
        db().collection('users').doc(techId).set(
          { current_ticket_id: complaintId, current_estate_id: estateId },
          { merge: true }
        ).catch(err => console.error('[FM] Failed to set tech busy in /users:', err))
      );

      // Update estate-scoped fan-out
      promises.push(
        db().collection(P.technicians(estateId)).doc(techId).set(
          { current_ticket_id: complaintId, current_estate_id: estateId },
          { merge: true }
        ).catch(err => console.error('[FM] Failed to set tech busy in technicians fan-out:', err))
      );

      // Notify technician
      const techMessage = `You have been assigned to ticket: "${after.subject_of_matter || 'Maintenance Task'}".`;
      const techNotifRef = db().collection(P.notifications(estateId)).doc();
      promises.push(techNotifRef.set({
        id: techNotifRef.id,
        title: 'New Job Assigned',
        details: techMessage,
        target_uid: [techId],
        estate_id: estateId,
        created_date: FieldValue.serverTimestamp(),
        notification_type: 'facilityMaintenance',
        notification_target: 'technician',
        users_viewed: [],
        complaint_id: complaintId,
        source: 'estate',
        general: false,
      }));
    }

    // ── 3. Technician free — clear busy state on completion/cancellation ────
    const terminalStatuses = ['Completed', 'Cancelled', 'Pending Sign-off'];
    if (before.assigned_technician_id &&
        !terminalStatuses.includes(before.status) &&
        terminalStatuses.includes(after.status)) {
      const techId = before.assigned_technician_id;

      promises.push(
        db().collection('users').doc(techId).set(
          { current_ticket_id: null, current_estate_id: null },
          { merge: true }
        ).catch(err => console.error('[FM] Failed to clear tech in /users:', err))
      );

      promises.push(
        db().collection(P.technicians(estateId)).doc(techId).set(
          { current_ticket_id: null, current_estate_id: null },
          { merge: true }
        ).catch(err => console.error('[FM] Failed to clear tech in technicians fan-out:', err))
      );
    }

    return Promise.all(promises);
  });
