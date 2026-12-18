const assert = require('node:assert/strict');
const http = require('node:http');
const test = require('node:test');
const bridge = require('./bridge.js');

test('preflight and worker failures return CORS headers', async () => {
  const previousHost = process.env.DB_HOST;
  delete process.env.DB_HOST;
  const server = http.createServer(bridge);
  try {
    await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
    const url = `http://127.0.0.1:${server.address().port}/__lostly?__lostly_path=/api/auth/login`;
    const preflight = await fetch(url, {
      method: 'OPTIONS',
      headers: {
        Origin: 'http://localhost:64544',
        'Access-Control-Request-Method': 'POST',
        'Access-Control-Request-Headers': 'content-type',
      },
    });
    assert.equal(preflight.status, 204);
    assert.equal(preflight.headers.get('access-control-allow-origin'), '*');
    assert.match(preflight.headers.get('access-control-allow-headers'), /content-type/);

    const failed = await fetch(url, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: '{}',
    });
    assert.equal(failed.status, 502);
    assert.equal(failed.headers.get('access-control-allow-origin'), '*');
    assert.deepEqual(await failed.json(), { message: 'API temporarily unavailable' });
  } finally {
    if (previousHost === undefined) delete process.env.DB_HOST;
    else process.env.DB_HOST = previousHost;
    await new Promise((resolve) => server.close(resolve));
  }
});
