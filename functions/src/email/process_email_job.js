/**
 * process_email_job.js - Firestore onCreate Trigger
 *
 * Listens for new documents in `email_dispatch_jobs/{jobId}` and processes
 * bulk email delivery asynchronously with full timeout budget (up to 540 seconds).
 */

import { firestore as firestoreV1, runWith } from 'firebase-functions/v1';
import { getFirestore, FieldPath, FieldValue } from 'firebase-admin/firestore';
import { sendStandardEmail } from './email_templates.js';

const db = () => getFirestore();

export const onEmailJobCreated = runWith({
  timeoutSeconds: 540,
  memory: '512MB',
}).firestore
  .document('email_dispatch_jobs/{jobId}')
  .onCreate(async (snap, context) => {
    const jobData = snap.data();
    if (!jobData || jobData.status !== 'pending') return;

    const jobId = context.params.jobId;
    const jobRef = snap.ref;

    console.log(`⚡ [EMAIL JOB STARTED] Processing job ${jobId}: "${jobData.subject}"`);

    // 1. Mark status as processing
    await jobRef.update({
      status: 'processing',
      processingStartedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    try {
      const {
        subject,
        title,
        message,
        senderName,
        subHeader,
        actionText,
        actionUrl,
        dictionary,
        outro,
        uids = [],
        directEmails = [],
      } = jobData;

      const recipientMap = new Map(); // email (lowercase) -> { email, name }

      // 2. Add direct emails
      for (const email of directEmails) {
        if (typeof email === 'string' && email.includes('@')) {
          const clean = email.trim().toLowerCase();
          if (!recipientMap.has(clean)) {
            recipientMap.set(clean, { email: clean, name: 'Resident' });
          }
        }
      }

      // 3. Resolve UIDs from Firestore
      const uidList = Array.isArray(uids)
        ? uids.filter((id) => typeof id === 'string' && id.trim().length > 0)
        : [];

      const unresolvedUids = new Set(uidList);

      if (uidList.length > 0) {
        // Query global /users collection in chunks of 30
        for (let i = 0; i < uidList.length; i += 30) {
          const chunk = uidList.slice(i, i + 30);
          const usersSnap = await db()
            .collection('users')
            .where(FieldPath.documentId(), 'in', chunk)
            .get();

          for (const doc of usersSnap.docs) {
            const u = doc.data();
            const uid = doc.id;
            unresolvedUids.delete(uid);

            if (
              u &&
              u.email &&
              u.deactivated !== true &&
              u.is_deactivated !== true &&
              u.isDeactivated !== true
            ) {
              const clean = u.email.trim().toLowerCase();
              if (clean.includes('@') && !recipientMap.has(clean)) {
                recipientMap.set(clean, {
                  email: clean,
                  name: u.name || u.fullName || u.displayName || 'Resident',
                });
              }
            } else if (u && u.estate_id) {
              // User exists globally but email was missing; try subcollection fallback
              try {
                const subUserDoc = await db()
                  .collection('estates')
                  .doc(u.estate_id)
                  .collection('users')
                  .doc(uid)
                  .get();

                if (subUserDoc.exists) {
                  const subData = subUserDoc.data();
                  if (subData?.email && !subData.is_deactivated && !subData.deactivated) {
                    const clean = subData.email.trim().toLowerCase();
                    if (clean.includes('@') && !recipientMap.has(clean)) {
                      recipientMap.set(clean, {
                        email: clean,
                        name: subData.name || subData.fullName || 'Resident',
                      });
                    }
                  }
                }
              } catch (_) {}
            }
          }
        }

        // Subcollection fallback for UIDs not found in global /users at all
        if (unresolvedUids.size > 0 && unresolvedUids.size <= 100) {
          for (const uid of unresolvedUids) {
            try {
              const subSnap = await db()
                .collectionGroup('users')
                .where(FieldPath.documentId(), '==', uid)
                .limit(1)
                .get();

              if (!subSnap.empty) {
                const subData = subSnap.docs[0].data();
                if (subData?.email && !subData.is_deactivated && !subData.deactivated) {
                  const clean = subData.email.trim().toLowerCase();
                  if (clean.includes('@') && !recipientMap.has(clean)) {
                    recipientMap.set(clean, {
                      email: clean,
                      name: subData.name || subData.fullName || 'Resident',
                    });
                  }
                }
              }
            } catch (_) {}
          }
        }
      }

      const finalRecipients = Array.from(recipientMap.values());

      if (finalRecipients.length === 0) {
        console.warn(`⚠️ [EMAIL JOB ${jobId}] No valid recipient emails found.`);
        await jobRef.update({
          status: 'failed',
          errorMessage: 'No valid recipient email address could be resolved.',
          completedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });
        return;
      }

      console.log(
        `🚀 [EMAIL JOB ${jobId}] Dispatching "${subject}" to ${finalRecipients.length} resolved recipients...`
      );

      // 4. Send emails in parallel batches
      const batchSize = 10;
      let sentCount = 0;
      let failedCount = 0;
      const failedEmails = [];

      for (let i = 0; i < finalRecipients.length; i += batchSize) {
        const chunk = finalRecipients.slice(i, i + batchSize);

        const results = await Promise.allSettled(
          chunk.map((recipient) =>
            sendStandardEmail({
              to: recipient.email,
              recipientName: recipient.name,
              subject,
              title: title || subject,
              message,
              subHeader,
              senderName,
              actionText,
              actionUrl,
              dictionary,
              outro,
            })
          )
        );

        results.forEach((res, index) => {
          if (res.status === 'fulfilled') {
            sentCount++;
          } else {
            failedCount++;
            failedEmails.push({
              email: chunk[index].email,
              reason: res.reason?.message || String(res.reason),
            });
            console.error(
              `❌ [EMAIL JOB ${jobId}] Failed to send to ${chunk[index].email}:`,
              res.reason
            );
          }
        });

        // Periodic progress checkpoint for large batches (> 50 items)
        if (finalRecipients.length > 50 && (i + batchSize) % 50 === 0) {
          await jobRef.update({
            sentCount,
            failedCount,
            updatedAt: FieldValue.serverTimestamp(),
          });
        }
      }

      const finalStatus =
        failedCount === 0 ? 'done' : sentCount > 0 ? 'partial_failure' : 'failed';

      await jobRef.update({
        status: finalStatus,
        totalResolved: finalRecipients.length,
        sentCount,
        failedCount,
        failedEmails: failedEmails.slice(0, 50),
        completedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      console.log(
        `✅ [EMAIL JOB ${jobId}] Completed with status "${finalStatus}". Sent: ${sentCount}, Failed: ${failedCount}`
      );
    } catch (error) {
      console.error(`💥 [EMAIL JOB ${jobId}] Fatal error:`, error);
      await jobRef.update({
        status: 'failed',
        errorMessage: error.message || String(error),
        completedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
  });
