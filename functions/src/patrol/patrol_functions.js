import { pubsub } from 'firebase-functions/v1';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, Timestamp, FieldValue } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { P } from '../paths.js';

try { initializeApp(); } catch (e) { /* already initialized */ }

const db = () => getFirestore();

/**
 * Rotates the active guard on each schedule daily at 6:00 AM (WAT = UTC+1).
 * Reads guard_ids array, computes which index is assigned, and writes guard_id
 * + guard_name so existing patrol creation logic continues to work unchanged.
 *
 * Rotation is deterministic based on the schedule's Start Date instead of the
 * universal Unix epoch. Day 1 (Start Date) = Guard index 0.
 */
export const rotateGuardAssignments = pubsub
  .schedule('0 5 * * *') // 5 AM UTC = 6 AM WAT (UTC+1)
  .onRun(async () => {
    const now = new Date();
    // Use WAT shifted 6 hours back so "day" turns over at 6:00 AM WAT
    const shiftedNow = new Date(now.getTime() + 60 * 60 * 1000 - 6 * 60 * 60 * 1000);
    const todayIndex = Math.floor(shiftedNow.getTime() / (1000 * 60 * 60 * 24));

    console.log(`[ROTATE] Shifted Day index: ${todayIndex}`);

    const schedulesSnap = await db()
      .collectionGroup('patrol_schedules')
      .where('active', '==', true)
      .get();

    if (schedulesSnap.empty) {
      console.log('[ROTATE] No active schedules.');
      return;
    }

    const batch = db().batch();
    let rotated = 0;

    for (const doc of schedulesSnap.docs) {
      const schedule = doc.data();
      const guardIds = schedule.guard_ids || [];
      const guardNames = schedule.guard_names || [];

      if (guardIds.length <= 1) {
        // Single guard: nothing to rotate
        continue;
      }

      const startMs = schedule.start_date ? schedule.start_date.toMillis() : (schedule.created_at ? schedule.created_at.toMillis() : 0);
      const shiftedStart = new Date(startMs + 60 * 60 * 1000 - 6 * 60 * 60 * 1000);
      const startDayIndex = Math.floor(shiftedStart.getTime() / (1000 * 60 * 60 * 24));

      const daysSinceStart = Math.max(0, todayIndex - startDayIndex);

      const idx = daysSinceStart % guardIds.length;
      const newGuardId = guardIds[idx];
      const newGuardName = guardNames[idx] || '';

      if (newGuardId === schedule.guard_id) {
        // Already on the right guard
        continue;
      }

      batch.update(doc.ref, {
        guard_id: newGuardId,
        guard_name: newGuardName,
        updated_at: Timestamp.fromDate(now),
      });

      console.log(
        `[ROTATE] Schedule ${doc.id}: ${schedule.guard_name} → ${newGuardName} (idx ${idx})`
      );
      rotated++;
    }

    await batch.commit();
    console.log(`[ROTATE] Done. Rotated ${rotated} schedule(s).`);
  });

/**
 * Generates patrol tasks from active schedules.
 *
 * Runs every 2 minutes.
 * Schedules now run 24/7 — there is NO start/end time window. A schedule
 * runs continuously until it is paused. The only gate is the frequency slot.
 *
 * Patrol ID format: {scheduleId}_{YYYY-MM-DD}_{slotStartMinutes}
 */
export const generatePatrolTasks = pubsub
  .schedule('every 2 minutes')
  .onRun(async () => {
    const now = new Date();
    // Convert to WAT (UTC+1)
    const localNow = new Date(now.getTime() + 60 * 60 * 1000);
    const currentHour = localNow.getUTCHours();
    const currentMinute = localNow.getUTCMinutes();
    const currentMinutesOfDay = currentHour * 60 + currentMinute;

    // Shift by 6 hours for generating day boundaries
    const shiftedNow = new Date(now.getTime() + 60 * 60 * 1000 - 6 * 60 * 60 * 1000);
    const dateStr = shiftedNow.toISOString().split('T')[0]; // Yields correct logical day (e.g. 5AM belongs to prev day)

    // Calculate minutes into the "logical day" which starts at 6 AM
    const activeMinutesOfDay = (currentMinutesOfDay - 360 + 1440) % 1440;

    console.log(
      `[PATROL-GEN] ===== RUN START ===== Local time: ${currentHour}:${String(currentMinute).padStart(2, '0')} (Active mins: ${activeMinutesOfDay})`
    );

    // ── Apply Scheduled Edits (Pending Updates) ──────────────────────
    try {
      const pendingUpdatesSnap = await db()
        .collectionGroup('patrol_schedules')
        .where('pending_update_date', '<=', Timestamp.fromDate(now))
        .get();

      if (!pendingUpdatesSnap.empty) {
        console.log(`[PATROL-GEN] Found ${pendingUpdatesSnap.docs.length} schedules with active pending updates. Executing transition...`);
        const batch = db().batch();
        let wipeCount = 0;

        for (const doc of pendingUpdatesSnap.docs) {
          const data = doc.data();
          const pendingMap = data.pending_update || {};

          // Overwrite main fields with pending payload, and drop the pending wrappers
          const updatePayload = {
            ...pendingMap,
            pending_update: FieldValue.delete(),
            pending_update_date: FieldValue.delete(),
            updated_at: Timestamp.fromDate(now),
          };
          batch.update(doc.ref, updatePayload);

          // We must wipe existing "pending" tasks for this schedule because
          // they were generated under the old configuration rules.
          const staleTasksSnap = await db()
            .collectionGroup('patrols')
            .where('schedule_id', '==', doc.id)
            .where('status', '==', 'pending')
            .get();

          for (const pt of staleTasksSnap.docs) {
            batch.delete(pt.ref);
            wipeCount++;
          }
        }
        await batch.commit();
        console.log(`[PATROL-GEN] Transition complete. Wiped ${wipeCount} obsolete pending task(s).`);
      }
    } catch (e) {
      console.error(`[PATROL-GEN] ❌ Error applying pending updates:`, e.message || e);
    }

    const schedulesSnap = await db()
      .collectionGroup('patrol_schedules')
      .where('active', '==', true)
      .get();

    if (schedulesSnap.empty) {
      console.log('[PATROL-GEN] No active patrol schedules found.');
      return;
    }

    console.log(
      `[PATROL-GEN] Found ${schedulesSnap.docs.length} active schedule(s)`
    );

    for (const scheduleDoc of schedulesSnap.docs) {
      const schedule = scheduleDoc.data();
      const estateId = schedule.estate_id || scheduleDoc.ref.parent.parent.id;

      try {
        console.log(
          `[PATROL-GEN] --- Processing schedule: ${scheduleDoc.id} (zone: ${schedule.zone_name}, guard: ${schedule.guard_name}) ---`
        );

        // ── Gatekeeper: Start Date ───────────────────────────────────────
        if (schedule.start_date) {
          const startMs = schedule.start_date.toMillis();
          // Since start dates enforce a 6 AM start logically, we check if local shifted time is past the start
          // To be precise, patrols can start generating IF current time >= start_date (which will typically be 6:00 AM WAT)
          if (now.getTime() < startMs) {
            console.log(`[PATROL-GEN]   SKIP: Current time is before Start Date (${schedule.start_date.toDate().toISOString()})`);
            continue;
          }
        }

        // ── Determine frequency and which slot we are currently in ──────
        const freqMins = parseFrequencyMinutes(schedule.frequency);
        if (!freqMins) {
          console.log(
            `[PATROL-GEN]   SKIP: Could not parse frequency '${schedule.frequency}'`
          );
          continue;
        }

        // Current slot: which frequency-block within the 6AM-based day we are in
        const slotIndex = Math.floor(activeMinutesOfDay / freqMins);
        const slotStartActiveMinutes = slotIndex * freqMins;
        const minutesIntoSlot = activeMinutesOfDay - slotStartActiveMinutes;

        // Convert active slot start back to local minutes (for ID purposes and readability)
        const slotStartLocalMinutes = (slotStartActiveMinutes + 360) % 1440;

        // Only generate within the first window (min(15, freqMins)) minutes of the slot
        const windowSize = Math.min(15, freqMins);

        console.log(
          `[PATROL-GEN]   freqMins=${freqMins} slotIndex=${slotIndex} slotLocalStart=${slotStartLocalMinutes} minutesIntoSlot=${minutesIntoSlot} windowSize=${windowSize}`
        );

        if (minutesIntoSlot >= windowSize) {
          console.log(
            `[PATROL-GEN]   SKIP: Past generation window (${minutesIntoSlot} >= ${windowSize})`
          );
          continue;
        }

        // ── Idempotent patrol ID ─────────────────────────────────────────
        const patrolId = `${schedule.schedule_id}_${dateStr}_${slotStartLocalMinutes}`;
        console.log(`[PATROL-GEN]   Patrol ID: ${patrolId}`);

        const existingPatrol = await db()
          .collection(P.patrols(estateId))
          .doc(patrolId)
          .get();

        if (existingPatrol.exists) {
          console.log(`[PATROL-GEN]   SKIP: Patrol already exists`);
          continue;
        }

        // ── Zone validation ──────────────────────────────────────────────
        const zoneDoc = await db()
          .collection(P.patrolZones(estateId))
          .doc(schedule.zone_id)
          .get();

        if (!zoneDoc.exists || !zoneDoc.data().active) {
          console.warn(
            `[PATROL-GEN]   SKIP: zone ${schedule.zone_id} does not exist or is inactive`
          );
          continue;
        }

        const zoneStreets = zoneDoc.data().streets || [];
        if (zoneStreets.length === 0) {
          console.warn(
            `[PATROL-GEN]   SKIP: zone ${schedule.zone_id} has no streets configured`
          );
          continue;
        }

        // ── Beacon selection ─────────────────────────────────────────────
        const beaconsSnap = await db()
          .collection(P.beacons(estateId))
          .where('estate_id', '==', estateId)
          .where('active', '==', true)
          .get();

        const zoneBeacons = beaconsSnap.docs
          .map((d) => d.data())
          .filter((b) => zoneStreets.includes(b.street));

        console.log(
          `[PATROL-GEN]   Beacons: ${zoneBeacons.length} matched from ${beaconsSnap.docs.length} total`
        );

        if (zoneBeacons.length === 0) {
          console.warn(
            `[PATROL-GEN]   SKIP: zone ${schedule.zone_id} has no active beacons on its streets`
          );
          continue;
        }

        // ── Checkpoint order (always sequential) ────────────────────────
        const checkpointOrder = zoneBeacons
          .sort((a, b) => {
            if (a.street !== b.street) return a.street.localeCompare(b.street);
            return a.position - b.position;
          })
          .map((b) => b.beacon_id);

        // ── Deterministic guard rotation ─────────────────────────────────
        // Calculate which guard is on duty TODAY based on start date
        const todayIndex = Math.floor(shiftedNow.getTime() / (1000 * 60 * 60 * 24));
        const startMs = schedule.start_date ? schedule.start_date.toMillis() : (schedule.created_at ? schedule.created_at.toMillis() : 0);
        const shiftedStart = new Date(startMs + 60 * 60 * 1000 - 6 * 60 * 60 * 1000);
        const startDayIndex = Math.floor(shiftedStart.getTime() / (1000 * 60 * 60 * 24));
        const daysSinceStart = Math.max(0, todayIndex - startDayIndex);

        const guardIds = schedule.guard_ids || [];
        const guardNames = schedule.guard_names || [];

        let assignedGuardId = schedule.guard_id || '';
        let assignedGuardName = schedule.guard_name || '';

        if (guardIds.length > 1) {
          const rotationIdx = daysSinceStart % guardIds.length;
          assignedGuardId = guardIds[rotationIdx];
          assignedGuardName = guardNames[rotationIdx] || '';
          console.log(
            `[PATROL-GEN]   Guard rotation: daysSinceStart=${daysSinceStart} idx=${rotationIdx} guard=${assignedGuardName}`
          );
        }

        // ── Deadline ─────────────────────────────────────────────────────
        const deadlineMinutes = schedule.max_round_minutes || 45;
        const startDelayMinutes = schedule.max_start_delay_minutes || 5;
        const deadline = new Date(now);
        deadline.setMinutes(
          deadline.getMinutes() + deadlineMinutes + startDelayMinutes
        );

        // ── Supersede stale patrols for this schedule ────────────────────
        // Any patrol for the same schedule that is still pending or in_progress
        // at the time a new slot is generated is considered abandoned.
        const staleSnap = await db()
          .collectionGroup('patrols')
          .where('schedule_id', '==', scheduleDoc.id)
          .where('status', 'in', ['pending', 'in_progress'])
          .get();

        if (!staleSnap.empty) {
          const supersedeBatch = db().batch();
          for (const staleDoc of staleSnap.docs) {
            const stalePatrol = staleDoc.data();
            // Mark as abandoned
            supersedeBatch.update(staleDoc.ref, {
              status: 'abandoned',
              end_time: Timestamp.fromDate(now),
            });
            // Record a slot_superseded violation as a sub-document
            const violationId = `${stalePatrol.patrol_id}_slot_superseded`;
            const violationRef = staleDoc.ref.collection('violations').doc(violationId);
            supersedeBatch.set(violationRef, {
              violation_id: violationId,
              patrol_id: stalePatrol.patrol_id,
              type: 'slot_superseded',
              detected_at: Timestamp.fromDate(now),
              severity: stalePatrol.status === 'in_progress' ? 'high' : 'medium',
              description: stalePatrol.status === 'in_progress'
                ? `Guard was mid-patrol when the next slot was generated. Patrol abandoned. Guard: ${stalePatrol.guard_name}`
                : `Patrol was never started before the next slot was generated. Guard: ${stalePatrol.guard_name}`,
              metadata: {
                superseded_by: patrolId,
                guard_id: stalePatrol.guard_id,
                previous_status: stalePatrol.status,
                deadline: stalePatrol.deadline_time,
              },
            });
          }
          await supersedeBatch.commit();
          console.log(
            `[PATROL-GEN]   Superseded ${staleSnap.size} stale patrol(s) for schedule ${scheduleDoc.id}`
          );
        }

        // ── Create patrol document ────────────────────────────────────────
        const patrolData = {
          patrol_id: patrolId,
          schedule_id: scheduleDoc.id,
          guard_id: assignedGuardId,
          guard_name: assignedGuardName,
          zone_id: schedule.zone_id,
          zone_name: schedule.zone_name,
          estate_id: estateId,
          start_time: null,
          end_time: null,
          status: 'pending',
          mode: 'sequential',
          deadline_time: Timestamp.fromDate(deadline),
          created_at: Timestamp.fromDate(now),
          checkpoint_order: checkpointOrder,
          total_checkpoints: checkpointOrder.length,
          scanned_checkpoints: 0,
          start_latitude: null,
          start_longitude: null,
          min_dwell_seconds: schedule.min_dwell_seconds || 5,
          max_start_delay_minutes: startDelayMinutes,
          max_round_minutes: deadlineMinutes,
        };

        await db().collection(P.patrols(estateId)).doc(patrolId).set(patrolData);

        console.log(
          `[PATROL-GEN]   ✅ CREATED patrol ${patrolId} with ${checkpointOrder.length} checkpoints`
        );

        // ── Push notification to guard ────────────────────────────────────
        try {
          await sendGuardNotification({ estateId: estateId, 
            guardId: assignedGuardId,
            title: 'Patrol Task Ready',
            body:
              `Your patrol for ${schedule.zone_name} is now active. ` +
              `You have ${deadlineMinutes} minutes to complete it.`,
            data: {
              type: 'patrol_task',
              patrol_id: patrolId,
              zone_name: schedule.zone_name,
            },
          });
          console.log(`[PATROL-GEN]   Notification sent for ${patrolId}`);
        } catch (notifErr) {
          console.warn(
            `[PATROL-GEN]   Notification FAILED for ${patrolId}:`,
            notifErr.message || notifErr
          );
        }
      } catch (err) {
        console.error(
          `[PATROL-GEN]   ❌ ERROR for schedule ${scheduleDoc.id}:`,
          err.message || err
        );
      }
    }

    console.log(`[PATROL-GEN] ===== RUN COMPLETE =====`);
  });

/**
 * Validates completed and overdue patrols, generates violation records.
 * Runs every 30 minutes.
 */
export const validatePatrols = pubsub
  .schedule('every 30 minutes')
  .onRun(async () => {
    const now = new Date();
    const cutoff = Timestamp.fromDate(now);

    // ── Pending patrols past deadline ─────────────────────────────────────
    const overdueSnap = await db()
      .collectionGroup('patrols')
      .where('status', '==', 'pending')
      .where('deadline_time', '<', cutoff)
      .get();

    for (const doc of overdueSnap.docs) {
      try {
        const patrol = doc.data();
        const deadlineDate = patrol.deadline_time.toDate();
        const hoursOverdue =
          (now.getTime() - deadlineDate.getTime()) / (1000 * 60 * 60);

        if (hoursOverdue >= 12) {
          await doc.ref.update({
            status: 'abandoned',
            end_time: Timestamp.fromDate(now),
          });
          console.log(
            `Marked patrol ${patrol.patrol_id} as abandoned (12+ hours overdue)`
          );
          continue;
        }

        const violationId = `${patrol.patrol_id}_time_overrun`;
        const existing = await doc.ref
          .collection('violations')
          .doc(violationId)
          .get();

        if (!existing.exists) {
          await doc.ref.collection('violations').doc(violationId).set({
            violation_id: violationId,
            patrol_id: patrol.patrol_id,
            type: 'time_overrun',
            detected_at: Timestamp.fromDate(now),
            severity: 'high',
            description:
              `Patrol was not started before the deadline. Guard: ${patrol.guard_name}`,
            metadata: {
              deadline: patrol.deadline_time,
              guard_id: patrol.guard_id,
            },
          });
          console.log(
            `Added time_overrun violation for pending patrol ${patrol.patrol_id}`
          );
        }
      } catch (err) {
        console.error(`Error validating patrol ${doc.id}:`, err);
      }
    }

    // ── In-progress patrols past deadline ────────────────────────────────
    const overdueActiveSnap = await db()
      .collectionGroup('patrols')
      .where('status', '==', 'in_progress')
      .where('deadline_time', '<', cutoff)
      .get();

    for (const doc of overdueActiveSnap.docs) {
      try {
        const patrol = doc.data();
        const violationId = `${patrol.patrol_id}_time_overrun`;
        const existing = await doc.ref
          .collection('violations')
          .doc(violationId)
          .get();

        if (!existing.exists) {
          await doc.ref.collection('violations').doc(violationId).set({
            violation_id: violationId,
            patrol_id: patrol.patrol_id,
            type: 'time_overrun',
            detected_at: Timestamp.fromDate(now),
            severity: 'medium',
            description:
              `Patrol exceeded its deadline but is still in progress. ` +
              `Guard: ${patrol.guard_name}, ` +
              `Progress: ${patrol.scanned_checkpoints}/${patrol.total_checkpoints}`,
            metadata: {
              deadline: patrol.deadline_time,
              guard_id: patrol.guard_id,
              progress:
                patrol.scanned_checkpoints / patrol.total_checkpoints,
            },
          });
          console.log(
            `Added time overrun violation for in-progress patrol ${patrol.patrol_id}`
          );
        }
      } catch (err) {
        console.error(`Error validating active patrol ${doc.id}:`, err);
      }
    }

    // ── Check recently completed patrols for missed checkpoints ──────────
    const oneHourAgo = new Date(now.getTime() - 60 * 60 * 1000);
    const completedSnap = await db()
      .collectionGroup('patrols')
      .where('status', '==', 'completed')
      .where('end_time', '>=', Timestamp.fromDate(oneHourAgo))
      .get();

    for (const doc of completedSnap.docs) {
      try {
        const patrol = doc.data();

        // Backup lateness stamp using the correct timing anchors:
        //   started_late   → start_time > created_at + max_start_delay_minutes
        //   completed_late → end_time   > start_time + max_round_minutes
        if (patrol.end_time) {
          const endMs = patrol.end_time.toMillis();
          let needsUpdate = false;
          const updateData = {};

          // ── Completion lateness ───────────────────────────────
          if (patrol.start_time) {
            const startMs = patrol.start_time.toMillis();
            const roundMins = patrol.max_round_minutes || 45;
            const roundDeadlineMs = startMs + roundMins * 60 * 1000;

            if (endMs > roundDeadlineMs && patrol.completed_late !== true) {
              needsUpdate = true;
              updateData.completed_late = true;
              updateData.late_by_minutes = Math.floor(
                (endMs - roundDeadlineMs) / 60000
              );
            }

            // ── Start lateness ────────────────────────────────────
            const createdMs = patrol.created_at ? patrol.created_at.toMillis() : 0;
            const startDelayMins = patrol.max_start_delay_minutes || 5;
            const startDeadlineMs = createdMs + startDelayMins * 60 * 1000;

            if (startMs > startDeadlineMs && patrol.started_late !== true) {
              needsUpdate = true;
              updateData.started_late = true;
              updateData.started_late_by_minutes = Math.floor(
                (startMs - startDeadlineMs) / 60000
              );
            }
          }

          if (needsUpdate) {
            await doc.ref.update(updateData);
            console.log(
              `[VALIDATE] Stamped lateness for patrol ${patrol.patrol_id}`
            );
          }
        }

        const checkpointOrder = patrol.checkpoint_order || [];
        if (checkpointOrder.length === 0) continue;

        const [checkpointsSnap, violationsSnap] = await Promise.all([
          doc.ref.collection('checkpoints').get(),
          doc.ref.collection('violations').get(),
        ]);

        const scannedBeaconIds = new Set(
          checkpointsSnap.docs.map((d) => d.data().beacon_id)
        );
        const existingViolationIds = new Set(
          violationsSnap.docs.map((d) => d.id)
        );

        for (const beaconId of checkpointOrder) {
          if (scannedBeaconIds.has(beaconId)) continue;

          const violationId = `${patrol.patrol_id}_${beaconId}_missed`;
          if (existingViolationIds.has(violationId)) continue;

          await doc.ref.collection('violations').doc(violationId).set({
            violation_id: violationId,
            patrol_id: patrol.patrol_id,
            type: 'missed_checkpoint',
            checkpoint_id: beaconId,
            detected_at: Timestamp.fromDate(now),
            severity: 'high',
            description:
              `Guard did not scan beacon ${beaconId} during patrol. ` +
              `Guard: ${patrol.guard_name}`,
            metadata: {
              guard_id: patrol.guard_id,
              beacon_id: beaconId,
              total_checkpoints: checkpointOrder.length,
              scanned_checkpoints: scannedBeaconIds.size,
            },
          });

          console.log(
            `Missed checkpoint: patrol ${patrol.patrol_id}, beacon ${beaconId}`
          );
        }
      } catch (err) {
        console.error(
          `Error checking missed checkpoints for ${doc.id}:`,
          err
        );
      }
    }
  });

// ── FCM notification helper ───────────────────────────────────────────────────

async function sendGuardNotification({ estateId, guardId, title, body, data }) {
  const tokenDoc = await db()
    .collection(P.tokens(estateId))
    .doc(guardId)
    .get();

  if (!tokenDoc.exists) {

  
    console.warn(`[PATROL-GEN] No FCM token found for guard: ${guardId}`);
    return;
  }

  const fcmToken = tokenDoc.data().token;

  const stringifiedData = {};
  Object.entries(data || {}).forEach(([k, v]) => {
    stringifiedData[k] = String(v);
  });

  const res = await getMessaging().send({
    token: fcmToken,
    notification: { title, body },
    data: stringifiedData,
    android: { priority: 'high' },
    apns: {
      payload: { aps: { interruptionLevel: 'time-sensitive' } },
    },
  });

  console.log(`FCM response for ${guardId}:`, JSON.stringify(res));
}

// ── Utility ───────────────────────────────────────────────────────────────────

function parseFrequencyMinutes(freq) {
  const map = {
    every_5_minutes: 5,
    every_15_minutes: 15,
    every_30_minutes: 30,
    every_1_hour: 60,
    every_2_hours: 120,
    every_3_hours: 180,
    every_4_hours: 240,
    every_6_hours: 360,
    every_8_hours: 480,
    every_12_hours: 720,
  };
  return map[freq] || null;
}
