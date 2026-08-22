import fs from 'fs';
import path from 'path';
import dns from 'dns';

try {
  const resolver = new dns.Resolver();
  resolver.setServers(['8.8.8.8', '1.1.1.1', '8.8.4.4']);
  const origLookup = dns.lookup.bind(dns);

  dns.lookup = (hostname, options, callback) => {
    if (typeof options === 'function') {
      callback = options;
      options = {};
    }
    resolver.resolve4(hostname, (err, addresses) => {
      if (err || !addresses || addresses.length === 0) {
        return origLookup(hostname, options, callback);
      }
      if (options && options.all) {
        return callback(null, addresses.map((a) => ({ address: a, family: 4 })));
      }
      return callback(null, addresses[0], 4);
    });
  };
} catch (_) {}

if (!process.env.GCLOUD_PROJECT) {
  try {
    if (process.env.FIREBASE_CONFIG) {
      process.env.GCLOUD_PROJECT = JSON.parse(process.env.FIREBASE_CONFIG).projectId;
    }
  } catch (_) {}
  if (!process.env.GCLOUD_PROJECT) {
    process.env.GCLOUD_PROJECT = 'filter-2abf1';
  }
}

// Ensure .env variables are populated into process.env if not already present
if (!process.env.EMAIL_USER || !process.env.EMAIL_PASS) {
  try {
    const envPath = path.resolve(process.cwd(), '.env');
    if (fs.existsSync(envPath)) {
      const content = fs.readFileSync(envPath, 'utf8');
      content.split(/\r?\n/).forEach((line) => {
        const trimmed = line.trim();
        if (trimmed && !trimmed.startsWith('#') && trimmed.includes('=')) {
          const idx = trimmed.indexOf('=');
          const key = trimmed.slice(0, idx).trim();
          let val = trimmed.slice(idx + 1).trim();
          if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
            val = val.slice(1, -1);
          }
          if (key && !process.env[key]) {
            process.env[key] = val;
          }
        }
      });
    }
  } catch (_) {}
}
