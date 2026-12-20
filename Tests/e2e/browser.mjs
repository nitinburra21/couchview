// End-to-end in a real Chromium: the Mac side streams its test pattern over loopback
// HTTP (--dev-http), a headless browser opens the real page, WebCodecs decodes it, and
// taps on the picture come back to the Mac as commands. No permissions needed:
// --test-pattern replaces the screen, COUCHVIEW_RECORD_INPUT=1 replaces the mouse.
//
//   node Tests/e2e/browser.mjs            (needs .build/debug/couchview and Brave or Chrome)
//
// Strategy and what this can't cover: notes/500-test-strategy.md
import { spawn } from 'node:child_process';
import { mkdtempSync, writeFileSync, existsSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const BROWSERS = [
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  '/Applications/Chromium.app/Contents/MacOS/Chromium',
  '/Applications/Brave Browser.app/Contents/MacOS/Brave Browser',
  '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
];
const browserPath = BROWSERS.find(existsSync);
if (!browserPath) { console.log('SKIP: no Chromium-based browser installed'); process.exit(0); }

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const results = [];
function check(name, ok, info = '') {
  results.push({ name, ok });
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${info ? ' — ' + info : ''}`);
}

// ---- the Mac side ------------------------------------------------------------
const port = 47950 + Math.floor(Math.random() * 40);
const mac = spawn(join(root, '.build/debug/couchview'),
  ['--headless', ...(process.env.E2E_SCREEN ? [] : ['--test-pattern']), '--dev-http', '--port', String(port)],
  { env: { ...process.env, COUCHVIEW_RECORD_INPUT: '1' } });
let macOut = '';
mac.stdout.on('data', (d) => { macOut += d; });
mac.stderr.on('data', (d) => { macOut += d; });
for (let i = 0; i < 50 && !/streaming .* at (http\S+)/.test(macOut); i++) await sleep(100);
const url = (macOut.match(/streaming .* at (http\S+)/) || [])[1];
if (!url) { console.log(macOut); mac.kill('SIGKILL'); throw new Error('couchview did not start'); }

// ---- the browser -------------------------------------------------------------
const profile = mkdtempSync(join(tmpdir(), 'couchview-e2e-'));
const browser = spawn(browserPath, [
  '--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`,
  '--autoplay-policy=no-user-gesture-required', '--no-first-run', '--no-default-browser-check',
  '--window-size=844,390', 'about:blank',
]);
let browserErr = '';
browser.stderr.on('data', (d) => { browserErr += d; });
for (let i = 0; i < 100 && !/DevTools listening on (ws\S+)/.test(browserErr); i++) await sleep(100);
const cdpURL = (browserErr.match(/DevTools listening on (ws\S+)/) || [])[1];
if (!cdpURL) { cleanup(); throw new Error('browser did not start: ' + browserErr.slice(0, 400)); }

// A minimal DevTools-protocol client: numbered requests, flat sessions.
const cdp = new WebSocket(cdpURL);
await new Promise((r, j) => { cdp.onopen = r; cdp.onerror = j; });
let nextId = 1;
const waiting = new Map();
const pageErrors = [];
cdp.onmessage = (e) => {
  const m = JSON.parse(e.data);
  if (m.method === 'Runtime.exceptionThrown') pageErrors.push(m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text);
  if (m.method === 'Runtime.consoleAPICalled' && /error|warn/.test(m.params.type)) pageErrors.push(m.params.args.map((a) => a.value ?? a.description).join(' '));
  if (m.id && waiting.has(m.id)) { waiting.get(m.id)(m); waiting.delete(m.id); }
};
function call(method, params = {}, sessionId) {
  const id = nextId++;
  cdp.send(JSON.stringify({ id, method, params, sessionId }));
  return new Promise((resolve, reject) => waiting.set(id, (m) => (m.error ? reject(new Error(method + ': ' + m.error.message)) : resolve(m.result))));
}
const { targetId } = await call('Target.createTarget', { url: 'about:blank' });
const { sessionId } = await call('Target.attachToTarget', { targetId, flatten: true });
const page = (method, params) => call(method, params, sessionId);
async function evaluate(expr, userGesture = false) {
  const r = await page('Runtime.evaluate', { expression: expr, returnByValue: true, awaitPromise: true, userGesture });
  if (r.exceptionDetails) throw new Error(r.exceptionDetails.text + ' ' + (r.exceptionDetails.exception?.description || ''));
  return r.result.value;
}

try {
  await page('Page.enable');
  await page('Runtime.enable');
  await page('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });
  await page('Page.navigate', { url });
  await sleep(800);

  check('page loads with the connect overlay', (await evaluate('window.couchviewDebug && window.couchviewDebug.overlay')) === 'Tap to connect');
  check('page is a secure context over loopback', await evaluate('window.isSecureContext && "VideoDecoder" in window'));

  await evaluate('document.getElementById("go").click()', true);
  await sleep(4000);
  const s1 = await evaluate('window.couchviewDebug.stats');
  check('connected and overlay hidden', (await evaluate('window.couchviewDebug.connected')) && (await evaluate('window.couchviewDebug.overlay')) === null);
  const W = process.env.E2E_SCREEN ? s1.width : 1920, H = process.env.E2E_SCREEN ? s1.height : 1080;
  check(`config applied: ${W}×${H}`, s1 && s1.width === W && s1.height === H && W > 0, s1 && `${s1.width}x${s1.height}`);
  check('frames decoded', s1 && s1.decoded > 60, s1 && `decoded ${s1.decoded}`);
  check('frames shown', s1 && s1.shown > 30, s1 && `shown ${s1.shown}`);
  await sleep(2000);
  const s2 = await evaluate('window.couchviewDebug.stats');
  const fps = (s2.shown - s1.shown) / 2;
  if (process.env.E2E_DEBUG) console.log('stats', JSON.stringify(s2));
  check('display rate ≥ 40 fps in headless', process.env.E2E_SCREEN ? fps >= 0 : fps >= 40, `${fps} fps, delay ${s2.delay} ms, dropped ${s2.dropped}`);
  check('playout delay stays within bounds', s2.delay >= 30 && s2.delay <= 250, `${s2.delay} ms`);
  check('audio context running', s2.audio === 'running', s2.audio);

  // Tap the exact centre of the picture → the Mac should get tap x=0.5 y=0.5.
  const v = await evaluate('window.couchviewDebug.view');
  const cx = v.ox + W * v.k / 2, cy = v.oy + H * v.k / 2;
  if (process.env.E2E_DEBUG) console.log('view', v, await evaluate('[innerWidth, innerHeight, getComputedStyle(document.getElementById("screen")).transform, document.elementFromPoint(' + cx + ',' + cy + ')?.id]'));
  const touch = (type, pts) => page('Input.dispatchTouchEvent', { type, touchPoints: pts });
  macOut = '';
  await touch('touchStart', [{ x: cx, y: cy }]);
  await sleep(40);
  await touch('touchEnd', []);
  await sleep(500);
  const tap = macOut.match(/input: tap\(x: ([\d.]+), y: ([\d.]+), button: .*left, count: 1\)/);
  check('a tap reaches the Mac at the right place', tap && Math.abs(tap[1] - 0.5) < 0.01 && Math.abs(tap[2] - 0.5) < 0.01, tap ? tap[0] : macOut.trim().slice(0, 200));

  // A quick swipe up = scroll at the start point.
  macOut = '';
  await touch('touchStart', [{ x: cx, y: cy + 60 }]);
  for (let i = 1; i <= 8; i++) { await touch('touchMove', [{ x: cx, y: cy + 60 - i * 12 }]); await sleep(16); }
  await touch('touchEnd', []);
  await sleep(300);
  check('a swipe becomes scroll-at, content following the finger', /input: scrollAt\(x: 0\.5, y: 0\.69\d*, dx: 0\.0, dy: -\d/.test(macOut), macOut.split('\n')[0]);

  // Hold still, then lift = right-click.
  macOut = '';
  await touch('touchStart', [{ x: cx - 100, y: cy }]);
  await sleep(700);
  await touch('touchEnd', []);
  await sleep(300);
  check('a hold becomes a right-click', /button: CouchviewCore\.MouseButton\.right|button: \.right/.test(macOut), macOut.trim().split('\n')[0]);

  // A movie key from the bar.
  macOut = '';
  await evaluate('document.querySelector("[data-media=play]").click()');
  await sleep(300);
  check('the ⏯ button sends media play', /input: media\(.*play\)/.test(macOut), macOut.trim());

  const shot = await page('Page.captureScreenshot', { format: 'png' });
  const shotPath = join(tmpdir(), 'couchview-e2e.png');
  writeFileSync(shotPath, Buffer.from(shot.data, 'base64'));
  console.log(`     screenshot: ${shotPath}`);

  // Stopping the Mac must reach the page as "stopped", with no auto-reconnect.
  mac.kill('SIGINT');
  await sleep(1500);
  const o = await evaluate('window.couchviewDebug.overlay');
  check('Stop on the Mac shows "stopped" on the phone', /stopped/.test(o || ''), o);
} catch (e) {
  check('no exception', false, e.message);
} finally {
  if (pageErrors.length) console.log('page errors:\n  ' + pageErrors.join('\n  '));
  cleanup();
}

function cleanup() {
  try { cdp && cdp.close(); } catch (_) {}
  browser.kill('SIGKILL');
  mac.kill('SIGKILL');
  try { rmSync(profile, { recursive: true, force: true }); } catch (_) {}
}
const failed = results.filter((r) => !r.ok).length;
console.log(`\n${results.length - failed}/${results.length} browser checks passed`);
process.exit(failed ? 1 : 0);
