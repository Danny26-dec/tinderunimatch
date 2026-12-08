const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');

const host = '127.0.0.1';
const port = Number(process.env.MATCHU_LOCAL_WEB_PORT || 64101);
const emulatorMode = process.env.MATCHU_ENV === 'emulator';
const upstream = emulatorMode ? 'http://127.0.0.1:8788' : 'https://tinderunimatch.onrender.com';
const webRoot = path.resolve(process.env.MATCHU_LOCAL_WEB_ROOT || path.resolve(__dirname, emulatorMode ? '../build/web-emulator' : '../build/web'));
const maxRequestBytes = 10 * 1024 * 1024;
const mime = {
  '.css': 'text/css; charset=utf-8', '.html': 'text/html; charset=utf-8',
  '.ico': 'image/x-icon', '.jpeg': 'image/jpeg', '.jpg': 'image/jpeg',
  '.js': 'text/javascript; charset=utf-8', '.json': 'application/json; charset=utf-8',
  '.png': 'image/png', '.svg': 'image/svg+xml', '.ttf': 'font/ttf',
  '.wasm': 'application/wasm', '.webp': 'image/webp', '.woff': 'font/woff',
  '.woff2': 'font/woff2',
};

if (emulatorMode && (process.env.FIREBASE_AUTH_EMULATOR_HOST !== '127.0.0.1:9099' || process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080')) {
  console.error('Refusing local emulator UI without the expected Auth and Firestore emulators.');
  process.exit(1);
}
if (!emulatorMode && (process.env.FIREBASE_AUTH_EMULATOR_HOST || process.env.FIRESTORE_EMULATOR_HOST)) {
  console.error('Refusing the production-configured UI while emulator environment variables are set.');
  process.exit(1);
}
if (!Number.isInteger(port) || port < 1024 || port > 65535 || !fs.existsSync(path.join(webRoot, 'index.html'))) {
  console.error('Local MatchU Web is not built or its port is invalid.');
  process.exit(1);
}

function send(res, status, body, type = 'application/json; charset=utf-8') {
  res.writeHead(status, {
    'Cache-Control': 'no-store',
    'Content-Type': type,
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'same-origin',
  });
  res.end(body);
}

async function proxy(req, res, pathname) {
  if (req.method !== 'POST' || !/^\/api\/(?:session|logout|profile|social|chat|media|reports|verifications|admin|insights|account|categories|staff)(?:\/|$)/.test(pathname)) {
    return send(res, 404, JSON.stringify({ error: 'Ruta local no disponible.' }));
  }
  const headers = new Headers();
  for (const name of ['authorization', 'content-type', 'x-request-id', 'x-replace-id', 'x-match-id', 'x-media-kind', 'x-file-name']) {
    const value = req.headers[name];
    if (value) headers.set(name, value);
  }
  const chunks = [];
  let size = 0;
  try {
    for await (const chunk of req) {
      size += chunk.length;
      if (size > maxRequestBytes) return send(res, 413, JSON.stringify({ error: 'Solicitud demasiado grande.' }));
      chunks.push(chunk);
    }
    const response = await fetch(`${upstream}${pathname.slice(4)}${new URL(req.url, 'http://localhost').search}`, {
      method: 'POST', headers, body: Buffer.concat(chunks), signal: AbortSignal.timeout(120000),
    });
    const responseHeaders = {
      'Cache-Control': response.headers.get('cache-control') || 'private, no-store',
      'Content-Type': response.headers.get('content-type') || 'application/json; charset=utf-8',
      'X-Content-Type-Options': 'nosniff',
      'Referrer-Policy': 'same-origin',
    };
    for (const name of ['content-disposition', 'content-length']) {
      const value = response.headers.get(name);
      if (value) responseHeaders[name] = value;
    }
    res.writeHead(response.status, responseHeaders);
    res.end(Buffer.from(await response.arrayBuffer()));
  } catch (error) {
    const timeout = error?.name === 'TimeoutError' || error?.name === 'AbortError';
    send(res, timeout ? 504 : 502, JSON.stringify({ error: timeout ? 'Render no respondió a tiempo.' : 'No se pudo conectar con Render.' }));
  }
}

const server = http.createServer(async (req, res) => {
  const address = req.socket.remoteAddress;
  if (address !== '127.0.0.1' && address !== '::1' && address !== '::ffff:127.0.0.1') {
    return send(res, 403, JSON.stringify({ error: 'Solo se admite acceso local.' }));
  }
  let pathname;
  try { pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname); }
  catch { return send(res, 400, JSON.stringify({ error: 'Ruta inválida.' })); }
  if (pathname.startsWith('/api/')) return proxy(req, res, pathname);
  if (req.method !== 'GET' && req.method !== 'HEAD') return send(res, 405, JSON.stringify({ error: 'Método no permitido.' }));
  let file = path.resolve(webRoot, `.${pathname}`);
  if (file !== webRoot && !file.startsWith(`${webRoot}${path.sep}`)) return send(res, 400, 'Ruta inválida.');
  if (!fs.existsSync(file) || !fs.statSync(file).isFile()) {
    const isStaticResource = path.extname(pathname) !== '' ||
      ['/assets/', '/canvaskit/', '/icons/'].some(prefix => pathname.startsWith(prefix));
    if (isStaticResource) return send(res, 404, 'Recurso local no encontrado.', 'text/plain; charset=utf-8');
    file = path.join(webRoot, 'index.html');
  }
  const ext = path.extname(file).toLowerCase();
  res.writeHead(200, {
    'Cache-Control': file.endsWith('index.html') ? 'no-store' : 'public, max-age=300',
    'Content-Type': mime[ext] || 'application/octet-stream',
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'same-origin',
  });
  if (req.method === 'HEAD') return res.end();
  fs.createReadStream(file).pipe(res);
});

server.listen(port, host, () => console.log(`MatchU local: http://localhost:${port}/ (Firebase ${emulatorMode ? 'demo-matchu emulator' : 'base-af85d'}; API ${emulatorMode ? 'local emulator' : 'Render'}; solo loopback).`));
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => server.close(() => process.exit(0)));
