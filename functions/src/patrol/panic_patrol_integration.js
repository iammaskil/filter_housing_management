import { firestore } from 'firebase-functions/v1';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';

const db = () => getFirestore();

export const onPanicCreated = firestore
  .document('panics/{panicId}')
  .onCreate(async (snap, context) => {
    const panicData = snap.data();
    const panicId = context.params.panicId;
    const estateId = panicData.estateId;
    const address = panicData.address || '';
    const now = new Date();

    console.log(`[PANIC] Processing panic ${panicId} at: ${address}`);

    // ── 1. Extract street from address ────────────────────────────────────
    // Sort by descending length to prevent partial-match bugs (e.g. "Street A"
    // matching before "Street AB").
    let panicStreet = null;
    const estateDoc = await db().collection('estates').doc(estateId).get();

    if (estateDoc.exists) {
      const streetsOrBlocks = estateDoc.data().streets_or_blocks || [];
      const streetNames = streetsOrBlocks
        .map(s => s.name || s)
        .filter(Boolean)
        .sort((a, b) => b.length - a.length);

      for (const sName of streetNames) {
        if (address.toLowerCase().includes(sName.toLowerCase())) {
          panicStreet = sName;
          break;
        }
      }
    }

    console.log(`[PANIC] Mapped to street: ${panicStreet ?? 'unknown'}`);

    // ── 2. Find zones that cover the panic street ─────────────────────────
    // Using array-contains for an exact, index-friendly query.
    let matchingZoneIds = [];

    if (panicStreet) {
      const zonesSnap = await db()
        .collection('patrolZones')
        .where('estate_id', '==', estateId)
        .where('streets', 'array-contains', panicStreet)
        .get();

      matchingZoneIds = zonesSnap.docs.map(d => d.id);
      console.log(`[PANIC] Matching zones: [${matchingZoneIds.join(', ')}]`);
    }

    // ── 3. Get all in-progress patrols for the estate ─────────────────────
    const activePatrolsSnap = await db()
      .collection('patrols')
      .where('estate_id', '==', estateId)
      .where('status', '==', 'in_progress')
      .get();

    console.log(`[PANIC] Active patrols found: ${activePatrolsSnap.size}`);

    // ── 4. Dispatch priority logic ────────────────────────────────────────
    // Priority 1: Guard currently patrolling a zone that covers the panic street.
    // Priority 2: Any active guard in the estate (fallback).
    // Rationale: The guard in the correct zone has immediate geographic context.

    let assignedGuardId = null;
    let assignedGuardName = null;
    let assignedPatrolId = null;
    let dispatchReason = 'no_active_guard';

    if (!activePatrolsSnap.empty) {
      // Priority 1: Zone match
      if (matchingZoneIds.length > 0) {
        const matchingPatrol = activePatrolsSnap.docs.find(doc =>
          matchingZoneIds.includes(doc.data().zone_id)
        );

        if (matchingPatrol) {
          const d = matchingPatrol.data();
          assignedGuardId = d.guard_id;
          assignedGuardName = d.guard_name;
          assignedPatrolId = matchingPatrol.id;
          dispatchReason = 'zone_match';
          console.log(`[PANIC] Priority 1 dispatch: ${assignedGuardName} (zone match)`);
        }
      }

      // Priority 2: Any active guard
      if (!assignedGuardId) {
        const fallback = activePatrolsSnap.docs[0];
        const d = fallback.data();
        assignedGuardId = d.guard_id;
        assignedGuardName = d.guard_name;
        assignedPatrolId = fallback.id;
        dispatchReason = 'fallback_nearest_active';
        console.log(`[PANIC] Priority 2 dispatch: ${assignedGuardName} (fallback)`);
      }
    }

    // ── 5. Check coverage overdue status ──────────────────────────────────
    let lastPatrolTime = null;
    let patrolOverdue = false;

    if (panicStreet && matchingZoneIds.length > 0) {
      // Query uses zone_id 'in' only if we have matching zones (Firestore throws on empty 'in')
      const zoneIdBatch = matchingZoneIds.slice(0, 10); // Firestore 'in' max = 10 pre-v2024
      try {
        const completedSnap = await db()
          .collection('patrols')
          .where('estate_id', '==', estateId)
          .where('status', '==', 'completed')
          .where('zone_id', 'in', zoneIdBatch)
          .orderBy('end_time', 'desc')
          .limit(1)
          .get();

        if (!completedSnap.empty) {
          lastPatrolTime = completedSnap.docs[0].data().end_time;
          const diffHours =
            (now.getTime() - lastPatrolTime.toDate().getTime()) /
            (1000 * 60 * 60);
          patrolOverdue = diffHours > 1; // 1-hour SLA
          console.log(`[PANIC] Last patrol: ${diffHours.toFixed(1)}h ago. Overdue: ${patrolOverdue}`);
        } else {
          // No completed patrol found for this zone — treat as overdue
          patrolOverdue = true;
          console.log(`[PANIC] No completed patrol found for zone. Overdue: true`);
        }
      } catch (err) {
        console.warn(`[PANIC] Coverage check failed (non-fatal):`, err.message);
        // Non-fatal: proceed without overdue data
      }
    }

    // ── 6. Record violation on the assigned patrol (zone-match only) ──────
    // We only penalise a guard who was explicitly responsible for this zone —
    // not a fallback guard dispatched from a different zone.
    if (patrolOverdue && assignedPatrolId && dispatchReason === 'zone_match') {
      try {
        const violationId = `${assignedPatrolId}_overdue_at_panic_${panicId}`;
        await db()
          .collection('patrols')
          .doc(assignedPatrolId)
          .collection('violations')
          .doc(violationId)
          .set({
            violation_id: violationId,
            patrol_id: assignedPatrolId,
            type: 'patrol_overdue_at_incident',
            severity: 'medium',
            description: `Panic alert triggered at "${panicStreet}" while this zone's patrol coverage was overdue (>1 hr since last completed patrol).`,
            detected_at: Timestamp.fromDate(now),
            metadata: {
              panic_id: panicId,
              street: panicStreet,
              estate_id: estateId,
            },
          });
        console.log(`[PANIC] Violation recorded on patrol ${assignedPatrolId}`);
      } catch (err) {
        console.warn(`[PANIC] Failed to write violation (non-fatal):`, err.message);
      }
    }

    // ── 7. Update panic document with dispatch result ─────────────────────
    const updates = {
      patrolOverdue,
      dispatchReason,
      processedAt: Timestamp.fromDate(now),
    };

    if (assignedGuardId) {
      updates.assignedGuardId = assignedGuardId;
      updates.assignedGuardName = assignedGuardName;
    }
    if (lastPatrolTime) {
      updates.lastPatrolTime = lastPatrolTime.toDate().toISOString();
    }

    try {
      await snap.ref.update(updates);
    } catch (err) {
      console.error(`[PANIC] Failed to update panic doc:`, err);
    }

    // ── 8. Send FCM push notification to the assigned guard ───────────────
    if (assignedGuardId) {
      const title = '🚨 Emergency — respond immediately';
      const body = panicStreet
        ? `Panic alert on ${panicStreet}. Report to: ${address}`
        : `Panic alert at: ${address}. Respond immediately.`;

      try {
        const tokenSnap = await db()
          .collection('tokens')
          .where('uid', '==', assignedGuardId)
          .limit(1)
          .get();

        if (tokenSnap.empty) {
          console.warn(`[PANIC] No FCM token for guard ${assignedGuardId}`);
        } else {
          const fcmToken = tokenSnap.docs[0].data().token;

          await getMessaging().send({
            token: fcmToken,
            notification: { title, body },
            data: {
              route: '/panic_details',
              panic_id: panicId,
              dispatch_reason: dispatchReason,
            },
            android: { priority: 'high' },
            apns: {
              payload: { aps: { interruptionLevel: 'time-sensitive' } },
            },
          });

          console.log(`[PANIC] FCM sent to ${assignedGuardName} (${dispatchReason})`);
        }
      } catch (notifErr) {
        console.error(`[PANIC] FCM failed:`, notifErr.message || notifErr);
      }
    }

    console.log(
      `[PANIC] Done. Guard: ${assignedGuardName ?? 'none'}, ` +
      `Reason: ${dispatchReason}, Overdue: ${patrolOverdue}`
    );
  });
