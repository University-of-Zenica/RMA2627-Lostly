const { spawn } = require('node:child_process');
const http = require('node:http');
const path = require('node:path');
const { createInterface } = require('node:readline');
const { pipeline } = require('node:stream/promises');

let worker;

const corsHeaders = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, PATCH, DELETE, OPTIONS',
  'access-control-allow-headers': 'origin, content-type, accept, authorization',
};

function startWorker() {
  const missing = ['DB_HOST', 'DB_NAME', 'DB_USER', 'DB_PASSWORD', 'JWT_SECRET']
    .filter((key) => !process.env[key]);
  if (missing.length) {
    throw new Error(`Missing Vercel environment variables: ${missing.join(', ')}`);
  }
  const executable = process.platform === 'win32' ? 'lostly-api.exe' : 'lostly-api';
  const child = spawn(path.join(__dirname, executable), [], {
    cwd: __dirname,
    env: { ...process.env, LOSTLY_VERCEL_WORKER: '1' },
    stdio: ['ignore', 'pipe', 'pipe'],
    windowsHide: true,
  });

  const port = new Promise((resolve, reject) => {
    let stderr = '';
    const deadline = setTimeout(() => {
      reject(new Error('Dart API did not start in time'));
      child.kill();
    }, 15_000);
    child.stderr.setEncoding('utf8');
    child.stderr.on('data', (chunk) => {
      stderr = (stderr + chunk).slice(-8192);
    });
    const lines = createInterface({ input: child.stdout });
    lines.on('line', (line) => {
      const match = /^Lostly API running on port (\d+)$/.exec(line);
      if (!match) return;
      clearTimeout(deadline);
      resolve(Number(match[1]));
    });
    const stopped = (error) => {
      clearTimeout(deadline);
      if (worker === port) worker = undefined;
      reject(error);
    };
    child.once('error', stopped);
    child.once('exit', (code) => {
      const details = stderr.trim();
      stopped(
        new Error(
          `Dart API exited (${code})${details ? `; stderr: ${details}` : ''}`,
        ),
      );
    });
  });
  return port;
}

function apiPath(requestUrl) {
  const url = new URL(requestUrl, 'http://localhost');
  if (url.pathname === '/__lostly' || url.pathname === '/__lostly/') {
    const originalPath = url.searchParams.get('__lostly_path');
    if (!originalPath) return null;
    url.pathname = originalPath;
    url.searchParams.delete('__lostly_path');
  }
  if (url.pathname !== '/api' && !url.pathname.startsWith('/api/')) return null;
  return url.pathname + url.search;
}

function endWithError(response, status, message) {
  if (response.headersSent) {
    response.destroy();
    return;
  }
  response.writeHead(status, {
    ...corsHeaders,
    'content-type': 'application/json; charset=utf-8',
  });
  response.end(JSON.stringify({ message }));
}

module.exports = async function handleRequest(request, response) {
  const target = apiPath(request.url);
  if (target === null) {
    endWithError(response, 404, 'Not found');
    return;
  }
  if (request.method === 'OPTIONS') {
    response.writeHead(204, corsHeaders);
    response.end();
    return;
  }

  try {
    const port = await (worker ??= startWorker());
    if (response.destroyed) return;
    await new Promise((resolve, reject) => {
      const headers = { ...request.headers };
      delete headers.connection;
      delete headers.host;
      const upstream = http.request({
        hostname: '127.0.0.1',
        port,
        method: request.method,
        path: target,
        headers,
      }, (incoming) => {
        response.writeHead(incoming.statusCode, { ...incoming.headers, ...corsHeaders });
        pipeline(incoming, response).then(resolve, reject);
      });
      upstream.setTimeout(45_000, () => upstream.destroy(new Error('Dart API timed out')));
      upstream.once('error', reject);
      response.once('close', () => {
        if (!response.writableFinished) upstream.destroy(new Error('Client disconnected'));
      });
      request.once('error', (error) => upstream.destroy(error));
      request.pipe(upstream);
    });
  } catch (error) {
    console.error('Lostly bridge:', error.message);
    if (!response.destroyed) endWithError(response, 502, 'API temporarily unavailable');
  }
};
