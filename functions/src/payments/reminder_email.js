/**
 * reminder_email.js
 *
 * Sends grace-period and final-deadline payment reminder emails.
 */

import { getTransporter, mailgen } from '../email/email_transport.js';
import { formatDate, formatNaira } from '../email/email_templates.js';

/**
 * Sends a payment reminder email.
 *
 * @param {Object} options
 * @param {'grace_period' | 'final_reminder'} options.reminderType - Which email to send
 * @param {'dues' | 'rent' | 'bill'} options.paymentType - The category of payment
 * @param {Object} options.user - User document data
 * @param {string} options.itemName - Name/title of what is being paid for
 * @param {number} options.amount - The amount owed
 * @param {Date|Timestamp} options.dueDate - The original due date
 * @param {Date|Timestamp} options.graceEndDate - When the grace period expires
 * @param {string} [options.frequency] - Billing frequency (if applicable)
 */
export async function sendReminderEmail({
  reminderType,
  paymentType,
  user,
  itemName,
  amount,
  dueDate,
  graceEndDate,
  frequency,
}) {
  const isGrace = reminderType === 'grace_period';
  const residentName = user.name;
  const graceEndFormatted = formatDate(graceEndDate);
  const dueDateFormatted = formatDate(dueDate);
  const formattedAmount = formatNaira(amount);

  const addressParts = [
    user.house_number,
    user.block_or_street_name,
  ].filter(Boolean);
  const address = addressParts.length ? addressParts.join(', ') : 'your unit';

  const tableData = [
    { Item: 'Amount Due', Details: formattedAmount },
    ...(isGrace ? [{ Item: 'Original Due Date', Details: dueDateFormatted }] : []),
    { Item: 'Grace Period Deadline', Details: graceEndFormatted },
  ];

  if (frequency && paymentType !== 'bill') {
    tableData.push({ Item: 'Billing Cycle', Details: frequency });
  }

  const introTextGrace = [
    `Your payment for <strong>${itemName}</strong> at <strong>${address}</strong> is now past its due date.`,
    `You are now in the <strong>grace period</strong> — please pay before the deadline to avoid access restrictions.`,
  ];

  const introTextFinal = [
    `⚠️ URGENT: Your grace period for <strong>${itemName}</strong> ends on <strong>${graceEndFormatted}</strong> — less than 2 days away!`,
    `Your payment for <strong>${address}</strong> must be completed immediately to avoid access card deactivation.`,
  ];

  const body = isGrace
    ? {
        name: residentName,
        intro: introTextGrace,
        table: { data: tableData },
        action: {
          instructions: 'Open the Filter app to make your payment before the grace period expires:',
          button: {
            color: '#0D9488', // Filter Teal
            text: 'View Payment Details',
            link: 'https://filter-2abf1.web.app',
          },
        },
        outro: [
          'Your access card will be restricted if payment is not received by the grace period deadline.',
          'Contact estate management if you need assistance.',
        ],
      }
    : {
        name: residentName,
        intro: introTextFinal,
        table: { data: tableData },
        action: {
          instructions: 'Pay immediately through the Filter app to maintain your access:',
          button: {
            color: '#DC2626',
            text: '🚨 Pay Now',
            link: 'https://filter-2abf1.web.app',
          },
        },
        outro: [
          'Failure to pay by the deadline will result in your access card being deactivated.',
          'Contact estate management right away if you need assistance.',
        ],
      };

  const html = mailgen.generate({ body });
  const text = mailgen.generatePlaintext({ body });

  const subject = isGrace
    ? `Grace Period Started: ${itemName.toUpperCase()} — Filter Estate`
    : `Payment Reminder: ${itemName.toUpperCase()} — Action Required`;

  const sender = process.env.EMAIL_USER || 'no-reply@filterestate.com';
  await getTransporter().sendMail({
    from: `"Filter Estate" <${sender}>`,
    to: user.email,
    subject,
    text,
    html,
    headers: {
      'X-Mailer': 'Filter Estate Management Mailer',
      'X-Auto-Response-Suppress': 'OOF, AutoReply',
    },
  });

  console.log(`[EMAIL] ✓ Sent "${reminderType}" for ${paymentType} to ${user.email}`);
}
