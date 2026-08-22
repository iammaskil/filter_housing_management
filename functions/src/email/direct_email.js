/**
 * direct_email.js - HTTPS Callable Function
 *
 * Synchronous dispatch endpoint for targeted notifications (<= 50 recipients).
 * Returns real-time delivery status immediately.
 */

import { https as httpsv1, runWith } from 'firebase-functions/v1';
import { getFirestore, FieldPath } from 'firebase-admin/firestore';
import { sendStandardEmail } from './email_templates.js';

const db = () => getFirestore();

export const directEmail = runWith({
  timeoutSeconds: 120,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  // 1. Verify caller authentication
  if (!context.auth) {
    throw new httpsv1.HttpsError(
      'unauthenticated',
      'User must be authenticated to invoke the direct email service.'
    );
  }

  const {
    subject,
    title,
    message,
    body,
    uids,
    emails,
    directEmails,
    senderName = 'Filter Notification',
    subHeader,
    actionText,
    actionUrl,
    dictionary,
    outro,
  } = data || {};

  // 2. Validate core message payload
  const emailSubject = subject?.trim();
  if (!emailSubject || typeof emailSubject !== 'string') {
    throw new httpsv1.HttpsError(
      'invalid-argument',
      'A valid email subject is required.'
    );
  }

  const emailMessage = message || body;
  if (
    !emailMessage ||
    (typeof emailMessage !== 'string' && !Array.isArray(emailMessage)) ||
    (Array.isArray(emailMessage) && emailMessage.length === 0) ||
    (typeof emailMessage === 'string' && emailMessage.trim().length === 0)
  ) {
    throw new httpsv1.HttpsError(
      'invalid-argument',
      'A non-empty message body is required.'
    );
  }

  // 3. Collect targets
  const targetUids = Array.isArray(uids)
    ? uids.filter((id) => typeof id === 'string' && id.trim().length > 0)
    : [];

  const rawEmails = Array.isArray(directEmails)
    ? directEmails
    : Array.isArray(emails)
    ? emails
    : typeof emails === 'string'
    ? [emails]
    : [];

  const targetEmails = Array.from(
    new Set(
      rawEmails
        .filter((e) => typeof e === 'string' && e.includes('@'))
        .map((e) => e.trim().toLowerCase())
    )
  );

  const totalRawTargets = targetUids.length + targetEmails.length;
  if (totalRawTargets === 0) {
    throw new httpsv1.HttpsError(
      'invalid-argument',
      'At least one valid target UID or email address is required.'
    );
  }

  if (totalRawTargets > 50) {
    throw new httpsv1.HttpsError(
      'invalid-argument',
      'Target exceeds 50 recipients. Please use broadcastEmail for large audiences.'
    );
  }

  const recipientMap = new Map();

  // Add direct emails
  for (const email of targetEmails) {
    recipientMap.set(email, { email, name: 'Resident' });
  }

  // Resolve UIDs
  if (targetUids.length > 0) {
    for (let i = 0; i < targetUids.length; i += 30) {
      const chunk = targetUids.slice(i, i + 30);
      const usersSnap = await db()
        .collection('users')
        .where(FieldPath.documentId(), 'in', chunk)
        .get();

      for (const doc of usersSnap.docs) {
        const u = doc.data();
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
        }
      }
    }
  }

  const finalRecipients = Array.from(recipientMap.values());

  if (finalRecipients.length === 0) {
    return {
      success: false,
      totalTargeted: 0,
      sentCount: 0,
      failedCount: 0,
      message: 'No valid recipient email address could be resolved.',
    };
  }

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
          subject: emailSubject,
          title: title || emailSubject,
          message: emailMessage,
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
      }
    });
  }

  return {
    success: sentCount > 0,
    totalTargeted: finalRecipients.length,
    sentCount,
    failedCount,
    failedEmails: failedEmails.slice(0, 10),
    message: `Successfully delivered ${sentCount} of ${finalRecipients.length} emails.`,
  };
});
