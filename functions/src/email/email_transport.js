/**
 * email_transport.js
 *
 * Configures the shared Nodemailer transport and Mailgen generator.
 * All email modules import their transport/mailer instance from here.
 */

import nodemailer from 'nodemailer';
import Mailgen from 'mailgen';
import dns from 'dns';

let _transporter = null;

function customDnsLookup(hostname, options, callback) {
  if (typeof options === 'function') {
    callback = options;
    options = {};
  }
  try {
    const resolver = new dns.Resolver();
    resolver.setServers(['8.8.8.8', '1.1.1.1', '8.8.4.4']);
    resolver.resolve4(hostname, (err, addresses) => {
      if (err || !addresses || addresses.length === 0) {
        return dns.lookup(hostname, options, callback);
      }
      if (options && options.all) {
        const results = addresses.map((addr) => ({ address: addr, family: 4 }));
        return callback(null, results);
      }
      return callback(null, addresses[0], 4);
    });
  } catch (_) {
    return dns.lookup(hostname, options, callback);
  }
}

export function getTransporter() {
  if (_transporter) return _transporter;
  const user = process.env.EMAIL_USER;
  const pass = process.env.EMAIL_PASS;

  if (!user || !pass) {
    throw new Error('EMAIL_USER and EMAIL_PASS environment variables are required.');
  }

  _transporter = nodemailer.createTransport({
    host: 'smtp.gmail.com',
    port: 465,
    secure: true,
    auth: {
      user: user,
      pass: pass,
    },
    lookup: customDnsLookup,
    tls: { rejectUnauthorized: false },
  });
  return _transporter;
}

export const mailgen = new Mailgen({
  theme: 'default',
  product: {
    name: 'FILTER',
    link: 'https://filter-2abf1.web.app',
    logo: 'https://filter-2abf1.web.app/assets/images/app_logo.png',
    logoHeight: '44px',
    copyright: 'Copyright © 2026 Filter Housing & Estate Management. All rights reserved.',
  },
});

/**
 * Sends a Mailgen-rendered email using the configured transport.
 *
 * @param {Object} options
 * @param {string} options.to - Recipient email address
 * @param {string} options.subject - Email subject line
 * @param {Object} options.body - Mailgen body configuration object
 * @param {string} [options.senderName='Filter Notification'] - Custom sender display name
 * @param {string} [options.replyTo] - Optional reply-to address
 */
export async function sendRenderedMail({
  to,
  subject,
  body,
  senderName = 'Filter Notification',
  replyTo,
}) {
  const html = mailgen.generate({ body });
  const text = mailgen.generatePlaintext({ body });
  const senderAddress = process.env.EMAIL_USER || 'no-reply@filterestate.com';

  const mailOptions = {
    from: `"${senderName}" <${senderAddress}>`,
    to,
    subject,
    text,
    html,
    headers: {
      'X-Mailer': 'Filter Estate Management Mailer',
      'X-Auto-Response-Suppress': 'OOF, AutoReply',
    },
  };

  if (replyTo && typeof replyTo === 'string' && replyTo.includes('@')) {
    mailOptions.replyTo = replyTo;
  }

  return await getTransporter().sendMail(mailOptions);
}
