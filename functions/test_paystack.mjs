import fs from 'fs';
import https from 'https';

// Read .env file manually
const envContent = fs.readFileSync('.env', 'utf8');
const match = envContent.match(/PAYSTACK_SECRET_KEY=["']?(.*?)["']?(\r?\n|$)/);
const key = match ? match[1].trim() : null;

if (!key) {
    console.error('PAYSTACK_SECRET_KEY not found in .env');
    process.exit(1);
}

const options = {
    hostname: 'api.paystack.co',
    port: 443,
    path: '/transaction/verify/T932375341678916',
    method: 'GET',
    headers: {
        'Authorization': `Bearer ${key}`
    }
};

const req = https.request(options, (res) => {
    let data = '';
    res.on('data', (d) => {
        data += d;
    });
    res.on('end', () => {
        try {
            console.log('Status Code:', res.statusCode);
            console.log('Response:', JSON.stringify(JSON.parse(data), null, 2));
        } catch(e) {
            console.log('Raw Response:', data);
        }
    });
});

req.on('error', (error) => {
    console.error('Error:', error);
});

req.end();
