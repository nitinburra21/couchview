// Direct touch with exact timestamps (notes/111-touch-modes.md, notes/401-direct-touch-is-pure-too.md).
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createDirect, DEFAULTS } = require(path.join(__dirname, '../../web/touch.js'));

// A 1000×500 screen showing the whole picture, so fraction = px / size.
function rig() {
  const out = { sent: [], scroll: [], drag: [], pinch: [], hints: [] };
  const r = createDirect({
    send: (m) => out.sent.push(m),
    scrollAt: (x, y, dx, dy) => out.scroll.push({ x, y, dx, dy }),
    drag: (x, y) => out.drag.push({ x, y }),
    pinch: (kind) => out.pinch.push(kind),
    hint: (kind) => out.hints.push(kind),
  }, (x, y) => ({ x: Math.min(1, Math.max(0, x / 1000)), y: Math.min(1, Math.max(0, y / 500)) }));
  return { r, out };
}
const kinds = (out) => out.sent.map((m) => m.t + (m.b === 'right' ? ':right' : '') + (m.n > 1 ? 'x' + m.n : ''));
function tickUntil(r, from, to) { for (let t = from; t <= to; t += 16) r.tick(t); }

test('tap clicks exactly where it landed', () => {
  const { r, out } = rig();
  r.down(1, 250, 100, 0); r.up(1, 80);
  assert.deepEqual(out.sent, [{ t: 'tap', x: 0.25, y: 0.2, b: 'left', n: 1 }]);
});

test('a tiny wobble is still a tap', () => {
  const { r, out } = rig();
  r.down(1, 500, 250, 0); r.move(1, 505, 254, 30); r.up(1, 90);
  assert.deepEqual(kinds(out), ['tap']);
  assert.equal(out.scroll.length, 0);
});

test('two quick taps nearby = click then double-click', () => {
  const { r, out } = rig();
  r.down(1, 500, 250, 0); r.up(1, 60);
  r.down(1, 510, 255, 200); r.up(1, 260);
  assert.deepEqual(kinds(out), ['tap', 'tapx2']);
});

test('a third tap starts over (not a triple)', () => {
  const { r, out } = rig();
  for (const t0 of [0, 200, 400]) { r.down(1, 500, 250, t0); r.up(1, t0 + 60); }
  assert.deepEqual(kinds(out), ['tap', 'tapx2', 'tap']);
});

test('two taps far apart are two single clicks', () => {
  const { r, out } = rig();
  r.down(1, 100, 100, 0); r.up(1, 60);
  r.down(1, 800, 400, 200); r.up(1, 260);
  assert.deepEqual(kinds(out), ['tap', 'tap']);
});

test('two taps slow are two single clicks', () => {
  const { r, out } = rig();
  r.down(1, 500, 250, 0); r.up(1, 60);
  r.down(1, 500, 250, 60 + DEFAULTS.doubleMs + 50); r.up(1, 60 + DEFAULTS.doubleMs + 100);
  assert.deepEqual(kinds(out), ['tap', 'tap']);
});

test('hold still, lift = right-click where it was held, with a hint', () => {
  const { r, out } = rig();
  r.down(1, 300, 200, 0);
  tickUntil(r, 16, 600);
  r.up(1, 610);
  assert.deepEqual(out.sent, [{ t: 'tap', x: 0.3, y: 0.4, b: 'right', n: 1 }]);
  assert.deepEqual(out.hints, ['hold']);
});

test('no hint before the hold time', () => {
  const { r, out } = rig();
  r.down(1, 300, 200, 0);
  tickUntil(r, 16, DEFAULTS.holdMs - 20);
  assert.equal(out.hints.length, 0);
});

test('hold, then move = press at the start, drags, release at the end', () => {
  const { r, out } = rig();
  r.down(1, 100, 100, 0);
  tickUntil(r, 16, 500);
  for (let i = 1; i <= 10; i++) r.move(1, 100 + i * 30, 100 + i * 10, 500 + i * 16);
  r.up(1, 700);
  assert.deepEqual(out.sent[0], { t: 'press', x: 0.1, y: 0.2 });
  assert.deepEqual(out.sent.at(-1), { t: 'release', x: 0.4, y: 0.4 });
  assert.ok(out.drag.length >= 9);
  assert.deepEqual(out.drag.at(-1), { x: 0.4, y: 0.4 });
  assert.equal(out.scroll.length, 0);
});

test('quick swipe = scroll at the start point, deltas follow the finger', () => {
  const { r, out } = rig();
  r.down(1, 500, 400, 0);
  for (let i = 1; i <= 10; i++) r.move(1, 500, 400 - i * 20, i * 16);
  r.up(1, 180);
  assert.equal(out.sent.length, 0, 'a swipe must not click');
  assert.ok(out.scroll.every((s) => s.x === 0.5 && s.y === 0.8));
  const dy = out.scroll.reduce((a, s) => a + s.dy, 0);
  // The first 10 px are the slop; everything after it is sent.
  assert.ok(dy <= -180 && dy >= -200, `dy ${dy}`);
});

test('two fingers pinch the view and send nothing to the Mac', () => {
  const { r, out } = rig();
  r.down(1, 400, 250, 0); r.down(2, 600, 250, 5);
  r.move(1, 350, 250, 20); r.move(2, 650, 250, 20);
  r.up(1, 100); r.up(2, 110);
  assert.equal(out.sent.length, 0);
  assert.equal(out.scroll.length, 0);
  assert.deepEqual(out.pinch.filter((k) => k !== 'move'), ['start', 'end']);
});

test('the finger left behind after a pinch does not scroll or tap', () => {
  const { r, out } = rig();
  r.down(1, 400, 250, 0); r.down(2, 600, 250, 5);
  r.up(2, 100);
  r.move(1, 400, 100, 120); r.up(1, 200);
  assert.equal(out.sent.length, 0);
  assert.equal(out.scroll.length, 0);
});

test('a second finger during a drag ends the drag cleanly (no stuck button)', () => {
  const { r, out } = rig();
  r.down(1, 100, 100, 0);
  tickUntil(r, 16, 500);
  r.move(1, 200, 100, 520);
  r.down(2, 600, 300, 540);
  assert.deepEqual(kinds(out), ['press', 'release']);
});

test('cancel sends nothing, and a cancelled drag still releases', () => {
  const a = rig();
  a.r.down(1, 100, 100, 0); a.r.cancel(1, 50);
  assert.equal(a.out.sent.length, 0);
  const b = rig();
  b.r.down(1, 100, 100, 0); tickUntil(b.r, 16, 500); b.r.move(1, 300, 100, 520); b.r.cancel(1, 540);
  assert.deepEqual(kinds(b.out), ['press', 'release']);
});

test('three fingers are ignored until all lift', () => {
  const { r, out } = rig();
  r.down(1, 100, 100, 0); r.down(2, 200, 100, 1); r.down(3, 300, 100, 2);
  r.move(3, 400, 300, 20);
  r.up(1, 50); r.up(2, 51); r.up(3, 52);
  assert.equal(out.sent.length, 0);
  r.down(1, 500, 250, 400); r.up(1, 450);
  assert.deepEqual(kinds(out), ['tap']);
});

test('unknown pointer ids are ignored', () => {
  const { r, out } = rig();
  r.move(99, 1, 1, 0); r.up(99, 10); r.cancel(98, 20);
  assert.equal(out.sent.length, 0);
});

test('taps at the picture edge are clamped into 0..1', () => {
  const { r, out } = rig();
  r.down(1, -50, 900, 0); r.up(1, 40);
  assert.deepEqual(out.sent[0], { t: 'tap', x: 0, y: 1, b: 'left', n: 1 });
});

test('a slow still press that lifts before the hold is still a tap', () => {
  const { r, out } = rig();
  r.down(1, 500, 250, 0); tickUntil(r, 16, DEFAULTS.holdMs - 30); r.up(1, DEFAULTS.holdMs - 20);
  assert.deepEqual(kinds(out), ['tap']);
});

test('fuzz: 3000 random touch sequences never throw, and every press is released', () => {
  let s = 99;
  const rnd = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
  for (let run = 0; run < 3000; run++) {
    const { r, out } = rig();
    const down = new Set();
    let t = 0;
    for (let step = 0; step < 30; step++) {
      t += Math.floor(rnd() * 200);
      const id = 1 + Math.floor(rnd() * 3);
      const x = rnd() * 1200 - 100, y = rnd() * 700 - 100;
      const a = rnd();
      if (a < 0.3 && !down.has(id)) { r.down(id, x, y, t); down.add(id); }
      else if (a < 0.7) r.move(id, x, y, t);
      else if (a < 0.9) { r.up(id, t); down.delete(id); }
      else if (a < 0.95) { r.cancel(id, t); down.delete(id); }
      else r.tick(t);
    }
    for (const id of down) r.up(id, t + 10);
    let held = 0;
    for (const m of out.sent) {
      if (m.t === 'press') held++;
      if (m.t === 'release') held--;
      assert.ok(held === 0 || held === 1, 'never two presses at once');
      if ('x' in m) assert.ok(m.x >= 0 && m.x <= 1 && m.y >= 0 && m.y <= 1);
    }
    assert.equal(held, 0, 'every press has a release');
  }
});
