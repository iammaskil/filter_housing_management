const fs = require('fs');
const path = require('path');
const p = path.join(__dirname, 'package.json');
try {
  JSON.parse(fs.readFileSync(p, 'utf8'));
  console.log('OK');
} catch (e) {
  console.error('ERROR:', e.message);
  process.exit(1);
}
