// The real server under attack and under stress: auth, hostile input, network failure
// modes, backpressure, and TLS. No permissions needed (--test-pattern, recorded input).
//   node Tests/e2e/protocol.mjs
// notes/500-test-strategy.md · notes/115-threat-model.md · notes/305-backpressure-and-keyframes.md
import { spawn, execFileSync } from 'node:child_process';
import net from 'node:net';
import http from 'node:http';
import tls from 'node:tls';
import crypto from 'node:crypto';
import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const wire = createRequire(import.meta.url)(join(root, 'web/wire.js'));
const BIN = join(root, '.build/debug/couchview');
const SUPPORT = join(homedir(), 'Library/Application Support/couchview');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const results = [];
function check(name, ok, info = '') {
  results.push({ name, ok: !!ok });
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${info !== '' ? ' — ' + info : ''}`);
}

// ---- a couchview under test ----------------------------------------------------
async function launch(args) {
  const port = 48000 + Math.floor(Math.random() * 900);
  const p = spawn(BIN, ['--headless', '--test-pattern', '--port', String(port), ...args],
    { env: { ...process.env, COUCHVIEW_RECORD_INPUT: '1' } });
  const mac = { p, port, out: '', exited: null };
  p.stdout.on('data', (d) => { mac.out += d; });
  p.stderr.on('data', (d) => { mac.out += d; });
  p.on('exit', (code) => { mac.exited = code; });
  for (let i = 0; i < 60 && !/Ctrl-C to stop/.test(mac.out) && mac.exited === null; i++) await sleep(100);
  mac.token = readFileSync(join(SUPPORT, 'token'), 'utf8').trim();
  mac.inputs = () => mac.out.split('\n').filter((l) => l.startsWith('input: ')).map((l) => l.slice(7));
  mac.clear = () => { mac.out = ''; };
  mac.rssMB = () => Number(execFileSync('ps', ['-o', 'rss=', '-p', String(p.pid)]).toString().trim()) / 1024;
  return mac;
}

// ---- a WebSocket client that records everything --------------------------------
function client(url, opts = {}) {
  const ws = new WebSocket(url);
  ws.binaryType = 'arraybuffer';
  const c = { ws, texts: [], media: [], closed: null, opened: false };
  ws.onopen = () => { c.opened = true; if (opts.hello !== undefined) ws.send(opts.hello); };
  ws.onmessage = (e) => {
    if (typeof e.data === 'string') c.texts.push(JSON.parse(e.data));
    else c.media.push(wire.parse(e.data));
  };
  ws.onclose = (e) => { c.closed = { code: e.code, reason: e.reason }; };
  ws.onerror = () => {};
  c.video = () => c.media.filter((m) => m && m.kind === 'video');
  c.until = async (fn, ms = 3000) => { for (let t = 0; t < ms && !fn(); t += 20) await sleep(20); return fn(); };
  return c;
}
const hello = (token) => JSON.stringify({ t: 'hello', token });

// ---- a raw WebSocket over TCP, so a test can stop reading (a phone that stalls) ----
function rawWS(port, token) {
  return new Promise((resolve) => {
    const sock = net.connect(port, '127.0.0.1');
    sock.on('error', () => resolve(r));
    const key = crypto.randomBytes(16).toString('base64');
    let buf = Buffer.alloc(0), upgraded = false;
    const r = { sock, frames: [], bytes: 0 };
    sock.on('connect', () => sock.write(
      `GET /ws HTTP/1.1\r\nHost: 127.0.0.1:${port}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n` +
      `Sec-WebSocket-Key: ${key}\r\nSec-WebSocket-Version: 13\r\n\r\n`));
    sock.on('data', (d) => {
      buf = Buffer.concat([buf, d]);
      r.bytes += d.length;
      if (!upgraded) {
        const end = buf.indexOf('\r\n\r\n');
        if (end < 0) return;
        upgraded = true;
        buf = buf.subarray(end + 4);
        r.send(hello(token));
        resolve(r);
      }
      for (;;) {                               // parse server frames (unmasked)
        if (buf.length < 2) return;
        let len = buf[1] & 0x7f, off = 2;
        if (len === 126) { if (buf.length < 4) return; len = buf.readUInt16BE(2); off = 4; }
        else if (len === 127) { if (buf.length < 10) return; len = Number(buf.readBigUInt64BE(2)); off = 10; }
        if (buf.length < off + len) return;
        const op = buf[0] & 0x0f, payload = buf.subarray(off, off + len);
        if (op === 2) { const ab = payload.buffer.slice(payload.byteOffset, payload.byteOffset + payload.length); r.frames.push(wire.parse(ab)); }
        buf = buf.subarray(off + len);
      }
    });
    r.send = (text) => {                      // client frames must be masked
      const p = Buffer.from(text), mask = crypto.randomBytes(4);
      const head = p.length < 126 ? Buffer.from([0x81, 0x80 | p.length]) : Buffer.from([0x81, 0xfe, p.length >> 8, p.length & 255]);
      const body = Buffer.from(p.map((b, i) => b ^ mask[i % 4]));
      sock.write(Buffer.concat([head, mask, body]));
    };
  });
}

// node:http with no shared agent: fetch() and Node's WebSocket share undici's connection
// pool, and a pooled keep-alive socket once poisoned the next WebSocket (notes/500).
function httpGet(port, path, method = 'GET') {
  return new Promise((resolve) => {
    const req = http.request({ host: '127.0.0.1', port, path, method, agent: false, headers: { connection: 'close' } }, (res) => {
      res.resume();
      res.on('end', () => resolve({ status: res.statusCode, type: res.headers['content-type'], cache: res.headers['cache-control'], nosniff: res.headers['x-content-type-options'] }));
    });
    req.on('error', (e) => resolve({ status: 0, error: e.code || e.message }));
    req.setTimeout(3000, () => { req.destroy(); resolve({ status: 0, error: 'timeout' }); });
    req.end();
  });
}

const mac = await launch(['--dev-http']);
const URL_ = `ws://127.0.0.1:${mac.port}/ws`;
check('server starts', mac.exited === null && /streaming a test pattern/.test(mac.out));

try {
  // ---- HTTP surface --------------------------------------------------------
  const idx = await httpGet(mac.port, '/');
  check('GET / serves the page, no-store, nosniff', idx.status === 200 && /text\/html/.test(idx.type) && idx.cache === 'no-store' && idx.nosniff === 'nosniff');
  for (const f of ['app.js', 'wire.js', 'clock.js', 'player.js', 'touch.js', 'view.js', 'gestures.js', 'style.css', 'index.html']) {
    const r = await httpGet(mac.port, '/' + f);
    check(`GET /${f}`, r.status === 200, r.type);
  }
  for (const bad of ['/nope.js', '/../Package.swift', '/%2e%2e/Package.swift', '/..%2fPackage.swift', '/web/app.js', '/.DS_Store',
    '/index.html/../../etc/passwd', '/%00', '/' + 'a'.repeat(8000), '/ws/extra']) {
    const r = await httpGet(mac.port, bad);
    check(`no file outside the list: ${bad.slice(0, 40)}`, r.status >= 400 || r.status === 0, r.status);
  }
  check('POST / is not served', (await httpGet(mac.port, '/', 'POST')).status >= 400);

  // ---- authentication ------------------------------------------------------
  let c = client(URL_);                                           // never says hello
  const t0 = Date.now();
  await c.until(() => c.closed, 7000);
  check('no hello → closed after ~5 s, nothing sent', c.closed && Date.now() - t0 >= 4500 && c.media.length === 0, `${Date.now() - t0} ms, code ${c.closed && c.closed.code}`);

  for (const [name, h] of [
    ['wrong token', hello('x'.repeat(22))], ['empty token', hello('')], ['token as number', '{"t":"hello","token":42}'],
    ['not JSON', 'hello'], ['another command first', '{"t":"tap","x":0.5,"y":0.5}'], ['prefix of the token', hello(mac.token.slice(0, 21))],
    ['token plus a char', hello(mac.token + 'A')], ['case-flipped token', hello(mac.token.replace(/[a-z]/, (ch) => ch.toUpperCase()))],
  ]) {
    mac.clear();
    c = client(URL_, { hello: h });
    await c.until(() => c.closed);
    check(`rejects ${name}: bye bad-token, no media, no input`,
      c.texts.some((m) => m.t === 'bye' && m.reason === 'bad-token') && c.media.length === 0 && mac.inputs().length === 0,
      c.closed && c.closed.code);
  }

  // ---- a good session ------------------------------------------------------
  let a = client(URL_, { hello: hello(mac.token) });
  await a.until(() => a.video().length > 10);
  check('welcome comes first', a.texts[0] && a.texts[0].t === 'welcome' && a.texts[0].w === 1920 && a.texts[0].h === 1080);
  check('config before any video', a.media[0] && a.media[0].kind === 'config' && a.media[0].codec.startsWith('avc1.'));
  check('first video frame is a keyframe', a.video()[0].key);
  check('audio flows', await a.until(() => a.media.some((m) => m && m.kind === 'audio')));
  const pts = a.video().map((v) => v.pts);
  check('video pts strictly increase', pts.every((p, i) => i === 0 || p > pts[i - 1]));

  // Every input command, exactly as the Mac should see it.
  mac.clear();
  const inputs = [
    [{ t: 'tap', x: 0.25, y: 0.75 }, 'tap(x: 0.25, y: 0.75, button: CouchviewCore.MouseButton.left, count: 1)'],
    [{ t: 'tap', x: 0.5, y: 0.5, b: 'right' }, 'tap(x: 0.5, y: 0.5, button: CouchviewCore.MouseButton.right, count: 1)'],
    [{ t: 'tap', x: 0.5, y: 0.5, n: 2 }, 'tap(x: 0.5, y: 0.5, button: CouchviewCore.MouseButton.left, count: 2)'],
    [{ t: 'press', x: 0.1, y: 0.2 }, 'press(x: 0.1, y: 0.2)'],
    [{ t: 'drag', x: 0.3, y: 0.4 }, 'drag(x: 0.3, y: 0.4)'],
    [{ t: 'release', x: 0.3, y: 0.4 }, 'release(x: 0.3, y: 0.4)'],
    [{ t: 'scroll-at', x: 0.5, y: 0.5, dx: 0, dy: -12 }, 'scrollAt(x: 0.5, y: 0.5, dx: 0.0, dy: -12.0)'],
    [{ t: 'move', dx: 5, dy: -5 }, 'move(dx: 5.0, dy: -5.0)'],
    [{ t: 'click', b: 'left', n: 1 }, 'click(button: CouchviewCore.MouseButton.left, count: 1)'],
    [{ t: 'down', b: 'left' }, 'down(button: CouchviewCore.MouseButton.left)'],
    [{ t: 'up', b: 'left' }, 'up(button: CouchviewCore.MouseButton.left)'],
    [{ t: 'scroll', dx: 0, dy: 3 }, 'scroll(dx: 0.0, dy: 3.0)'],
    [{ t: 'key', k: 'space' }, 'key(CouchviewCore.Keys.Key.space)'],
    [{ t: 'media', k: 'volume_down' }, 'media(CouchviewCore.Keys.Media.volumeDown)'],
  ];
  for (const [msg] of inputs) a.ws.send(JSON.stringify(msg));
  await sleep(400);
  const got = mac.inputs();
  inputs.forEach(([msg, want], i) => check(`input ${msg.t}${msg.b ? ':' + msg.b : ''}${msg.n ? 'x' + msg.n : ''} arrives exactly`, got[i] === want, got[i]));

  // Hostile messages after a good hello: none reach the injector, the stream survives.
  mac.clear();
  const junk = ['', 'null', '[]', '{}', '{"t":"open","app":"Terminal"}', '{"t":"key","k":"../../bin/sh"}', '{"t":"key","k":"cmd"}',
    '{"t":"tap","x":"0.5","y":"0.5"}', '{"t":"tap","x":true,"y":false}', '{"t":"move","dx":1e999,"dy":0}', '{"t":"hello","token":"x"}',
    '{"t":"media","k":"shutdown"}', '\u0000\u0001', '{"t":"tap","x":0.5,"y":0.5', '🙂'.repeat(100), '{"t":"TAP","x":0.5,"y":0.5}',
    '[' .repeat(1000) + ']'.repeat(1000), '{"a":'.repeat(600) + '1' + '}'.repeat(600)];
  for (const j of junk) a.ws.send(j);
  a.ws.send(new Uint8Array([1, 2, 3, 4]));                                      // binary from the phone
  const before = a.video().length;
  await sleep(600);
  check(`${junk.length + 1} hostile messages: nothing injected`, mac.inputs().length === 0, mac.inputs().join(' | '));
  check('…and the stream keeps flowing', a.video().length > before + 10 && !a.closed);
  check('…and the server is alive', mac.exited === null);

  // Clamping end to end.
  mac.clear();
  a.ws.send(JSON.stringify({ t: 'tap', x: -9, y: 99, n: 50 }));
  a.ws.send(JSON.stringify({ t: 'move', dx: 1e12, dy: -1e12 }));
  await sleep(300);
  check('out-of-range values are clamped, not rejected', mac.inputs()[0] === 'tap(x: 0.0, y: 1.0, button: CouchviewCore.MouseButton.left, count: 3)' && mac.inputs()[1] === 'move(dx: 2000.0, dy: -2000.0)', mac.inputs().join(' | '));

  // 5000 messages in a burst: all delivered, in order.
  mac.clear();
  for (let i = 0; i < 5000; i++) a.ws.send(JSON.stringify({ t: 'move', dx: i % 7, dy: 1 }));
  await sleep(1500);
  const moves = mac.inputs().filter((l) => l.startsWith('move'));
  check('5000-message burst: all arrive, in order', moves.length === 5000 && moves.every((m, i) => m === `move(dx: ${(i % 7).toFixed(1)}, dy: 1.0)`), moves.length);

  // Keyframe on request.
  const n0 = a.video().length;
  a.ws.send('{"t":"key-frame"}');
  await a.until(() => a.video().slice(n0).some((v) => v.key), 1000);
  check('key-frame request → a keyframe within 1 s', a.video().slice(n0).some((v) => v.key));

  // An oversized message (bigger than the 4 KB frame limit) ends that session only.
  mac.clear();
  a.ws.send(JSON.stringify({ t: 'tap', x: 0.5, y: 0.5, pad: 'x'.repeat(10000) }));
  await a.until(() => a.closed, 3000);
  check('oversized frame closes that socket, nothing injected', a.closed && mac.inputs().filter((l) => l.startsWith('tap')).length === 0, a.closed && a.closed.code);

  // ---- newest wins ---------------------------------------------------------
  const first = client(URL_, { hello: hello(mac.token) });
  await first.until(() => first.video().length > 5);
  const second = client(URL_, { hello: hello(mac.token) });
  await second.until(() => second.video().length > 5);
  await first.until(() => first.closed);
  check('a second phone replaces the first: bye replaced', first.texts.some((m) => m.t === 'bye' && m.reason === 'replaced') && first.closed);
  check('…and the second streams', second.video().length > 5 && second.video()[0].key);

  // ---- a dropped connection mid-drag releases the button -----------------------
  mac.clear();
  second.ws.send(JSON.stringify({ t: 'press', x: 0.5, y: 0.5 }));
  await sleep(200);
  const raw = await rawWS(mac.port, mac.token);   // replaces `second`
  await sleep(300);
  check('session end → releaseAll (nothing stays pressed)', mac.inputs().includes('releaseAll'), mac.inputs().join(' | '));

  // ---- a phone that stops reading: memory stays bounded, recovery via keyframe ----
  await sleep(500);
  const rss0 = mac.rssMB();
  raw.sock.pause();
  await sleep(4000);
  const rss1 = mac.rssMB();
  const before2 = raw.frames.length;
  raw.sock.resume();
  await sleep(2500);
  const vids = raw.frames.slice(before2).filter((f) => f && f.kind === 'video');
  let gapsOk = true, gaps = 0;
  for (let i = 1; i < vids.length; i++) {
    if (vids[i].pts - vids[i - 1].pts > 150000) { gaps++; if (!vids[i].key) gapsOk = false; }
  }
  check('stalled reader: Mac memory stays bounded', rss1 - rss0 < 60, `${rss0.toFixed(0)} → ${rss1.toFixed(0)} MB`);
  check('stalled reader: stream resumes afterwards', vids.length > 30, `${vids.length} frames after resume`);
  check('stalled reader: every gap restarts on a keyframe', gapsOk, `${gaps} gap(s)`);
  raw.sock.destroy();

  // ---- junk at the socket level -------------------------------------------
  const socks = [];
  for (let i = 0; i < 60; i++) socks.push(net.connect(mac.port, '127.0.0.1'));   // idle connections
  const garbage = net.connect(mac.port, '127.0.0.1', () => garbage.write(crypto.randomBytes(4096)));
  const partial = net.connect(mac.port, '127.0.0.1', () => partial.write('GET / HTTP/1.1\r\nHost: x\r\n'));
  const tlsToPlain = tls.connect({ port: mac.port, host: '127.0.0.1', rejectUnauthorized: false });
  tlsToPlain.on('error', () => {});
  await sleep(800);
  const good = client(URL_, { hello: hello(mac.token) });
  check('after 60 idle sockets, random bytes, a half request and a TLS hello: a phone still connects', await good.until(() => good.video().length > 5));
  for (const s of [...socks, garbage, partial]) s.destroy();
  tlsToPlain.destroy();

  // ---- stop reaches the phone -----------------------------------------------
  mac.p.kill('SIGINT');
  await good.until(() => good.closed, 3000);
  check('SIGINT: the phone gets bye stopped', good.texts.some((m) => m.t === 'bye' && m.reason === 'stopped'));
  for (let i = 0; i < 30 && mac.exited === null; i++) await sleep(100);
  check('SIGINT: exit code 0', mac.exited === 0, mac.exited);
} catch (e) {
  check('no exception', false, e.stack);
} finally {
  mac.p.kill('SIGKILL');
}

// ---- TLS mode -------------------------------------------------------------------
{
  const m = await launch([]);
  const host = execFileSync('scutil', ['--get', 'LocalHostName']).toString().trim() + '.local';
  const ca = readFileSync(join(SUPPORT, 'ca.pem'));
  const probe = (opts) => new Promise((res) => {
    const s = tls.connect({ port: m.port, host: '127.0.0.1', servername: host, ...opts }, () => { res({ ok: true, v: s.getProtocol() }); s.destroy(); });
    s.on('error', (e) => res({ ok: false, e: e.code || e.message }));
  });
  check('TLS: trusted with the local CA', (await probe({ ca })).ok);
  const untrusted = await probe({});
  check('TLS: refused without the CA (what Safari sees before setup)', !untrusted.ok, untrusted.e);
  const wrongName = await probe({ ca, servername: 'evil.example.com' });
  check('TLS: refused for a name the certificate does not carry', !wrongName.ok, wrongName.e);
  const old = await probe({ ca, maxVersion: 'TLSv1.1', minVersion: 'TLSv1' });
  check('TLS: 1.0/1.1 refused', !old.ok, old.e);
  const plain = await httpGet(m.port, '/');
  check('TLS: plain HTTP to the TLS port gets nothing', plain.status === 0 || plain.status >= 400, plain.status || plain.error);
  const tlsOk = await probe({ ca });
  check('TLS: still serving after the bad clients', tlsOk.ok, tlsOk.v);
  m.p.kill('SIGINT');
  for (let i = 0; i < 30 && m.exited === null; i++) await sleep(100);
}

// ---- exit codes -----------------------------------------------------------------
{
  const blocker = net.createServer().listen(0, '127.0.0.1');
  await new Promise((r) => blocker.on('listening', r));
  const port = blocker.address().port;
  const run = (args) => new Promise((res) => {
    const p = spawn(BIN, args);
    const timer = setTimeout(() => { p.kill('SIGKILL'); res('hung'); }, 8000);
    p.on('exit', (code) => { clearTimeout(timer); res(code); });
  });
  check('exit 2: port in use', (await run(['--headless', '--test-pattern', '--dev-http', '--port', String(port)])) === 2);
  check('exit 2: unknown flag', (await run(['--wat'])) === 2);
  check('exit 2: bad port', (await run(['--port', '12'])) === 2);
  check('exit 0: --help', (await run(['--help'])) === 0);
  blocker.close();
}

const failed = results.filter((r) => !r.ok).length;
console.log(`\n${results.length - failed}/${results.length} protocol checks passed`);
process.exit(failed ? 1 : 0);
