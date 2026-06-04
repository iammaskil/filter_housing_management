import { pubsub } from 'firebase-functions/v1';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { P } from '../paths.js';

const db = () => getFirestore();

/**
 * Runs every hour to detect SLA breaches across all FM-enabled estates.
 *
 * SLA thresholds are read from each estate's sla_config subcollection
 * (keyed by priority: Low, Medium, High, Emergency). If no config is found
 * for a priority, sensible defaults are used.
 *
 * Logs a breach audit entry (once per check — duplicate suppression is
 * handled by checking `sla_breached` flag on the ticket itself).
 * Notifies all estate managers when a breach is detected.
 */
export const checkSlaBreaches = pubsub
  .schedule('every 1 hours')
  .onRun(async (_context) => {
    const estatesSnap = await db()
      .collection('estates')
      .where('features.facilityManagement', '==', true)
      .get();

    const now = new Date();
    const nowMs = now.getTime();
    const promises = [];

    for (const estateDoc of estatesSnap.docs) {
      const estateId = estateDoc.id;

      // Read per-priority SLA configs from the subcollection
      const slaSnap = await db().collection(P.slaConfig(estateId)).get();
      const slaByPriority = {};
      slaSnap.forEach(doc => {
        const d = doc.data();
        slaByPriority[d.priority] = {
          responseMs: (d.response_time_minutes ?? 120) * 60_000,
          resolutionMs: (d.resolution_time_minutes ?? 2880) * 60_000,
        };
      });

      // Defaults if no SLA config is set for a priority
      const defaultSla = { responseMs: 2 * 60 * 60_000, resolutionMs: 48 * 60 * 60_000 };
      const getSla = (priority) => slaByPriority[priority] || defaultSla;

      // ── Pending/Open tickets: check response SLA ─────────────────────────
      const pendingSnap = await db()
        .collection(P.complaints(estateId))
        .where('is_facility_maintenance', '==', true)
        .where('status', 'in', ['Pending', 'Open'])
        .get();

      for (const doc of pendingSnap.docs) {
        const ticket = doc.data();
        if (!ticket.created_at) continue;

        // Skip if already flagged
        if (ticket.sla_breached === true) continue;

        const sla = getSla(ticket.priority);
        const age = nowMs - ticket.created_at.toMillis();

        if (age > sla.responseMs) {
          promises.push(handleBreach(estateId, doc.id, 'Response SLA Breached', ticket, age));
          promises.push(doc.ref.set({ sla_breached: true }, { merge: true }));
        }
      }

      // ── Active tickets: check resolution SLA ─────────────────────────────
      const activeSnap = await db()
        .collection(P.complaints(estateId))
        .where('is_facility_maintenance', '==', true)
        .where('status', 'in', ['Assigned', 'Assessment', 'Pending Approval', 'Approved', 'In Progress'])
        .get();

      for (const doc of activeSnap.docs) {
        const ticket = doc.data();
        if (!ticket.created_at) continue;

        // Only flag once
        if (ticket.sla_breached === true) continue;

        const sla = getSla(ticket.priority);
        const age = nowMs - ticket.created_at.toMillis();

        if (age > sla.resolutionMs) {
          promises.push(handleBreach(estateId, doc.id, 'Resolution SLA Breached', ticket, age));
          promises.push(doc.ref.set({ sla_breached: true }, { merge: true }));
        }
      }
    }

    await Promise.all(promises);
    console.log(`[SLA Cron] Done. Checked all FM-enabled estates.`);
    return null;
  });

/**
 * Logs an SLA breach to audit_logs and notifies all managers in the estate.
 */
async function handleBreach(estateId, ticketId, breachType, ticket, ageMs) {
  const breachRef = db().collection(P.auditLogs(estateId)).doc();
  const ageHours = (ageMs / 3_600_000).toFixed(1);

  await breachRef.set({
    id: breachRef.id,
    estate_id: estateId,
    entity_type: 'complaint_sla',
    entity_id: ticketId,
    action: breachType,
    performed_by: 'system',
    performed_at: FieldValue.serverTimestamp(),
    previous_state: { age_hours: parseFloat(ageHours) },
    new_state: { sla_breached: true },
  });

  // Notify managers
  const managersSnap = await db()
    .collection(P.users(estateId))
    .where('user_type', '==', 'manager')
    .get();

  const notifPromises = managersSnap.docs.map(doc => {
    const notifRef = db().collection(P.notifications(estateId)).doc();
    return notifRef.set({
      id: notifRef.id,
      title: `SLA Breach — ${breachType}`,
      message: `Ticket "${ticket.subject_of_matter || ticketId}" has breached its SLA (${ageHours}h elapsed). Priority: ${ticket.priority || 'Unknown'}.`,
      user_id: doc.id,
      created_at: FieldValue.serverTimestamp(),
      type: 'sla_alert',
      read: false,
      complaint_id: ticketId,
    });
  });

  return Promise.all(notifPromises);
}
