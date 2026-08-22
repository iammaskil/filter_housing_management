/**
 * email_templates.js
 *
 * Mailgen template body builders and standard notification sending helpers.
 */

import { sendRenderedMail } from './email_transport.js';

export function formatDate(ts) {
  if (!ts) return 'N/A';
  const d = typeof ts.toDate === 'function' ? ts.toDate() : new Date(ts);
  return d.toLocaleDateString('en-NG', {
    weekday: 'long',
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  });
}

export function formatNaira(amount) {
  return `₦${Number(amount ?? 0).toLocaleString('en-NG')}`;
}

/**
 * Builds the Mailgen body object for standard notifications, broadcasts, and announcements.
 */
export function buildStandardNotificationBody({
  recipientName = 'Resident',
  subHeader,
  title,
  message,
  actionText,
  actionUrl,
  dictionary,
  outro,
}) {
  const introArray = [];

  if (subHeader) {
    introArray.push(
      `<div style="display: inline-block; padding: 4px 10px; background-color: #E6FFFA; color: #0D9488; font-size: 11px; font-weight: 700; border-radius: 6px; text-transform: uppercase; letter-spacing: 0.5px; margin-bottom: 8px;">${subHeader}</div>`
    );
  }

  if (title) {
    introArray.push(
      `<div style="font-size: 20px; font-weight: 700; color: #0F172A; line-height: 1.3; margin-top: 4px; margin-bottom: 12px;">${title}</div>`
    );
  }

  if (Array.isArray(message)) {
    introArray.push(...message);
  } else if (typeof message === 'string') {
    introArray.push(message);
  }

  const bodyConfig = {
    name: recipientName,
    intro: introArray,
  };

  if (dictionary && typeof dictionary === 'object' && Object.keys(dictionary).length > 0) {
    bodyConfig.dictionary = dictionary;
  }

  if (actionText && actionUrl) {
    bodyConfig.action = {
      instructions: 'To view further details or take action, tap the button below:',
      button: {
        color: '#0D9488', // Filter Teal
        text: actionText,
        link: actionUrl,
      },
    };
  }

  if (Array.isArray(outro) && outro.length > 0) {
    bodyConfig.outro = outro;
  } else {
    bodyConfig.outro = [
      'You are receiving this communication through the Filter Housing & Estate Management platform.',
      'If you have any questions or require assistance, please reply directly or contact administration.',
    ];
  }

  return bodyConfig;
}

/**
 * Sends a single standard Filter-branded notification email directly.
 */
export async function sendStandardEmail({
  to,
  subject,
  title,
  message,
  recipientName = 'Resident',
  senderName = 'Filter Notification',
  subHeader,
  replyTo,
  actionText,
  actionUrl,
  dictionary,
  outro,
}) {
  const body = buildStandardNotificationBody({
    recipientName,
    subHeader,
    title,
    message,
    actionText,
    actionUrl,
    dictionary,
    outro,
  });

  return await sendRenderedMail({
    to,
    subject: subject.trim(),
    body,
    senderName,
    replyTo,
  });
}
