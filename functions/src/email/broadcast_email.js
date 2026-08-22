/**
 * broadcast_email.js - HTTPS Callable Function
 *
 * Lightweight asynchronous dispatch endpoint for broadcast & multi-recipient emails.
 * Validates payload and enqueues an email dispatch job in Firestore, returning immediately.
 */

import { https as httpsv1, runWith } from 'firebase-functions/v1';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const db = () => getFirestore();

export const broadcastEmail = runWith({
  timeoutSeconds: 30,
  memory: '256MB',
}).https.onCall(async (data, context) => {
  // 1. Verify caller authentication
  if (!context.auth) {
    throw new httpsv1.HttpsError(
      'unauthenticated',
      'User must be authenticated to invoke the broadcast email service.'
    );
  }

  const {
    subject,
    title,
    message,
    body, // alias for message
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

  if (targetUids.length === 0 && targetEmails.length === 0) {
    throw new httpsv1.HttpsError(
      'invalid-argument',
      'At least one valid target UID or email address is required.'
    );
  }

  // 4. Create email dispatch job document
  const jobRef = db().collection('email_dispatch_jobs').doc();
  const jobId = jobRef.id;

  const jobPayload = {
    jobId,
    status: 'pending',
    subject: emailSubject,
    title: title?.trim() || emailSubject,
    message: emailMessage,
    senderName,
    subHeader: subHeader || null,
    actionText: actionText || null,
    actionUrl: actionUrl || null,
    dictionary: dictionary || null,
    outro: Array.isArray(outro) ? outro : null,
    uids: targetUids,
    directEmails: targetEmails,
    totalTargeted: targetUids.length + targetEmails.length,
    sentCount: 0,
    failedCount: 0,
    failedEmails: [],
    createdBy: context.auth.uid,
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  };

  await jobRef.set(jobPayload);

  console.log(
    `📥 [BROADCAST QUEUED] Job ${jobId} created with ${targetUids.length} UIDs and ${targetEmails.length} direct emails.`
  );

  return {
    success: true,
    jobId,
    totalTargeted: jobPayload.totalTargeted,
    message: 'Broadcast job queued successfully for delivery.',
  };
});
