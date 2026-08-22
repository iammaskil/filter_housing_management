/**
 * otp_email.js
 *
 * Sends device login verification and security OTP emails.
 */

import { getTransporter, mailgen } from '../email/email_transport.js';

/**
 * Sends a 6-digit Device Login Verification OTP email.
 *
 * @param {Object} options
 * @param {string} options.email - Recipient email
 * @param {string} [options.name] - User full name
 * @param {string} options.otp - 6-digit OTP code
 * @param {string} [options.deviceName='A new mobile device'] - Requested device model
 * @param {number} [options.expiresInMinutes=10] - Validity duration in minutes
 */
export async function sendDeviceLoginOtpEmail({
  email,
  name,
  otp,
  deviceName = 'A new mobile device',
  expiresInMinutes = 10,
}) {
  const recipientName = name || 'Filter User';

  const body = {
    name: recipientName,
    intro: [
      `A new login attempt was initiated for your Filter account from: <strong>${deviceName}</strong>.`,
      `Because your previous active phone is unavailable, use the following one-time verification code to authorize this device:`,
    ],
    dictionary: {
      'Verification Code': `<strong><span style="font-size: 24px; letter-spacing: 4px; color: #0D9488;">${otp}</span></strong>`,
      'Requested Device': deviceName,
      'Valid For': `${expiresInMinutes} minutes`,
    },
    outro: [
      '⚠️ If you did NOT attempt to log in, please do not share this code with anyone. Your account remains protected.',
      'For security assistance, contact your estate management office immediately.',
    ],
  };

  const html = mailgen.generate({ body });
  const text = mailgen.generatePlaintext({ body });
  const subject = `Your Filter Login Verification Code: ${otp}`;
  const sender = process.env.EMAIL_USER || 'no-reply@filterestate.com';

  await getTransporter().sendMail({
    from: `"Filter Security" <${sender}>`,
    to: email,
    subject,
    text,
    html,
    headers: {
      'X-Mailer': 'Filter Estate Security',
      'X-Auto-Response-Suppress': 'OOF, AutoReply',
    },
  });

  console.log(`[EMAIL] ✓ Sent Login Verification OTP to ${email} for device: ${deviceName}`);
}
