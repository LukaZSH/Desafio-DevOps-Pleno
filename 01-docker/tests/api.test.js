const http = require('http');

const BASE_URL = 'http://localhost:3000';

function makeRequest(path) {
  return new Promise((resolve, reject) => {
    http.get(`${BASE_URL}${path}`, (res) => {
      let data = '';

      res.on('data', (chunk) => {
        data += chunk;
      });

      res.on('end', () => {
        resolve({
          statusCode: res.statusCode,
          data: JSON.parse(data)
        });
      });
    }).on('error', (err) => {
      reject(err);
    });
  });
}

async function runTests() {
  console.log('Running API tests...\n');

  let passed = 0;
  let failed = 0;

  // Test 1: Health check
  try {
    const result = await makeRequest('/health');
    if (result.statusCode === 200 && result.data.status === 'healthy') {
      console.log('[PASS] GET /health - Status 200');
      passed++;
    } else {
      console.log('[FAIL] GET /health - Unexpected response');
      failed++;
    }
  } catch (error) {
    console.log('[FAIL] GET /health -', error.message);
    failed++;
  }

  // Test 2: Root endpoint
  try {
    const result = await makeRequest('/');
    if (result.statusCode === 200 && result.data.message) {
      console.log('[PASS] GET / - Status 200');
      passed++;
    } else {
      console.log('[FAIL] GET / - Unexpected response');
      failed++;
    }
  } catch (error) {
    console.log('[FAIL] GET / -', error.message);
    failed++;
  }

  // Test 3: Info endpoint
  try {
    const result = await makeRequest('/info');
    if (result.statusCode === 200 && result.data.nodejs) {
      console.log('[PASS] GET /info - Status 200');
      passed++;
    } else {
      console.log('[FAIL] GET /info - Unexpected response');
      failed++;
    }
  } catch (error) {
    console.log('[FAIL] GET /info -', error.message);
    failed++;
  }

  // Test 4: 404 handler
  try {
    const result = await makeRequest('/nonexistent');
    if (result.statusCode === 404) {
      console.log('[PASS] GET /nonexistent - Status 404');
      passed++;
    } else {
      console.log('[FAIL] GET /nonexistent - Expected 404');
      failed++;
    }
  } catch (error) {
    console.log('[FAIL] GET /nonexistent -', error.message);
    failed++;
  }

  console.log(`\nTests completed: ${passed} passed, ${failed} failed`);

  if (failed > 0) {
    process.exit(1);
  }
}

runTests();
