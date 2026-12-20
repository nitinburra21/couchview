// couchpad's gesture tests, copied with the module (notes/214-reuse-couchpads-gesture-recogniser.md).
// Only the require path changed: they prove the copy still behaves like the original.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createRecogniser } = require(path.join(__dirname, '../../web/gestures.js'));

function rig(settings = { speed: 1.6, invert: false }) {
  const out = { sent: [], move: [0, 0], scroll: [0, 0] };
  const r = createRecogniser({
    move: (x, y) => { out.move[0] += x; out.move[1] += y; },
    scroll: (x, y) => { out.scroll[0] += x; out.scroll[1] += y; },
    send: (m) => out.sent.push(m.t + (m.b ? ':' + m.b : '') + (m.n ? 'x' + m.n : '')),
  }, settings);
  return { r, out };
}
const drag = (r, id, x0, y0, t0, dx, dy, steps = 10, dt = 16) => {
  for (let i = 1; i <= steps; i++) r.move(id, x0 + (dx * i) / steps, y0 + (dy * i) / steps, t0 + i * dt);
  return t0 + steps * dt;
};

// ---- taps -----------------------------------------------------------------------
for (const ms of [0, 1, 50, 120, 199]) {
  test(`tap lasting ${ms} ms clicks`, () => {
    const { r, out } = rig(); r.down(1, 100, 100, 1000); r.up(1, 1000 + ms);
    assert.deepEqual(out.sent, ['click:leftx1']);
  });
}
for (const ms of [200, 250, 1000, 5000]) {
  test(`press lasting ${ms} ms is not a tap`, () => {
    const { r, out } = rig(); r.down(1, 100, 100, 0); r.up(1, ms);
    assert.deepEqual(out.sent, []);
  });
}
for (const d of [0, 3, 5, 7.9]) {
  test(`tap with ${d}px jitter still clicks`, () => {
    const { r, out } = rig(); r.down(1, 100, 100, 0); r.move(1, 100 + d, 100, 30); r.up(1, 60);
    assert.deepEqual(out.sent, ['click:leftx1']); assert.deepEqual(out.move, [0, 0]);
  });
}
for (const d of [8.5, 12, 40]) {
  test(`${d}px of movement is a move, not a tap`, () => {
    const { r, out } = rig(); r.down(1, 100, 100, 0); r.move(1, 100 + d, 100, 30); r.up(1, 60);
    assert.deepEqual(out.sent, []); assert.ok(out.move[0] > 0);
  });
}

// ---- double taps ------------------------------------------------------------------
for (const gap of [10, 100, 250, 299]) {
  test(`second tap ${gap} ms later double-clicks`, () => {
    const { r, out } = rig(); r.down(1, 100, 100, 0); r.up(1, 50);
    r.down(1, 102, 101, 50 + gap); r.up(1, 90 + gap);
    assert.deepEqual(out.sent, ['click:leftx1', 'click:leftx2']);
  });
}
for (const gap of [300, 400, 2000]) {
  test(`second tap ${gap} ms later is a new single click`, () => {
    const { r, out } = rig(); r.down(1, 100, 100, 0); r.up(1, 50);
    r.down(1, 100, 100, 50 + gap); r.up(1, 90 + gap);
    assert.deepEqual(out.sent, ['click:leftx1', 'click:leftx1']);
  });
}
test('second tap far away is a new single click', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.up(1, 50); r.down(1, 200, 100, 100); r.up(1, 140);
  assert.deepEqual(out.sent, ['click:leftx1', 'click:leftx1']);
});
test('triple tap = double click then single click', () => {
  const { r, out } = rig();
  r.down(1, 100, 100, 0); r.up(1, 40); r.down(1, 100, 100, 100); r.up(1, 140); r.down(1, 100, 100, 200); r.up(1, 240);
  assert.deepEqual(out.sent, ['click:leftx1', 'click:leftx2', 'click:leftx1']);
});

// ---- movement and acceleration ----------------------------------------------------
test('slow movement is precise (gain < 1.6x)', () => {
  const { r, out } = rig(); r.down(1, 0, 0, 0); drag(r, 1, 0, 0, 0, 50, 0, 25, 16); r.up(1, 500);
  assert.ok(out.move[0] > 30 && out.move[0] < 80, out.move[0]);
});
test('fast movement goes further than slow movement over the same distance', () => {
  const slow = rig(); slow.r.down(1, 0, 0, 0); drag(slow.r, 1, 0, 0, 0, 100, 0, 20, 16);
  const fast = rig(); fast.r.down(1, 0, 0, 0); drag(fast.r, 1, 0, 0, 0, 100, 0, 4, 8);
  assert.ok(fast.out.move[0] > slow.out.move[0] * 2);
});
test('movement direction is preserved on both axes', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); drag(r, 1, 100, 100, 0, -60, 40);
  assert.ok(out.move[0] < 0 && out.move[1] > 0);
});
for (const speed of [0.5, 1, 2, 4]) {
  test(`speed setting ${speed} scales movement linearly`, () => {
    const base = rig({ speed: 1, invert: false }); base.r.down(1, 0, 0, 0); drag(base.r, 1, 0, 0, 0, 80, 0);
    const s = rig({ speed, invert: false }); s.r.down(1, 0, 0, 0); drag(s.r, 1, 0, 0, 0, 80, 0);
    assert.ok(Math.abs(s.out.move[0] - base.out.move[0] * speed) < 1e-6);
  });
}
test('zero-time samples do not produce Infinity or NaN', () => {
  const { r, out } = rig(); r.down(1, 0, 0, 0); r.move(1, 20, 0, 0); r.move(1, 40, 0, 0);
  assert.ok(Number.isFinite(out.move[0]) && out.move[0] > 0);
});
test('time going backwards does not produce NaN', () => {
  const { r, out } = rig(); r.down(1, 0, 0, 100); r.move(1, 20, 0, 50); r.move(1, 40, 0, 60);
  assert.ok(Number.isFinite(out.move[0]));
});
test('movement before the slop threshold is not lost as a jump', () => {
  const { r, out } = rig(); r.down(1, 0, 0, 0); r.move(1, 5, 0, 16); r.move(1, 50, 0, 32);
  assert.ok(out.move[0] > 0);
});

// ---- two fingers -------------------------------------------------------------------
for (const ms of [20, 100, 259]) {
  test(`two-finger tap lasting ${ms} ms right-clicks`, () => {
    const { r, out } = rig(); r.down(1, 100, 100, 0); r.down(2, 140, 100, 5); r.up(1, ms); r.up(2, ms);
    assert.deepEqual(out.sent, ['click:rightx1']);
  });
}
test('slow two-finger press is not a right click', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.down(2, 140, 100, 5); r.up(1, 400); r.up(2, 400);
  assert.deepEqual(out.sent, []);
});
test('two-finger scroll follows the fingers', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.down(2, 140, 100, 0);
  for (let i = 1; i <= 5; i++) { r.move(1, 100, 100 + i * 10, i * 16); r.move(2, 140, 100 + i * 10, i * 16); }
  assert.ok(out.scroll[1] > 50 && out.move[1] === 0);
});
test('invert flips scroll but not movement', () => {
  const { r, out } = rig({ speed: 1.6, invert: true }); r.down(1, 100, 100, 0); r.down(2, 140, 100, 0);
  for (let i = 1; i <= 5; i++) { r.move(1, 100, 100 + i * 10, i * 16); r.move(2, 140, 100 + i * 10, i * 16); }
  assert.ok(out.scroll[1] < -50);
});
test('horizontal two-finger scroll', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.down(2, 100, 140, 0);
  for (let i = 1; i <= 5; i++) { r.move(1, 100 - i * 10, 100, i * 16); r.move(2, 100 - i * 10, 140, i * 16); }
  assert.ok(out.scroll[0] < -50 && Math.abs(out.scroll[1]) < 1e-9);
});
test('scrolling never right-clicks', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.down(2, 140, 100, 0);
  r.move(1, 100, 140, 30); r.move(2, 140, 140, 30); r.up(1, 60); r.up(2, 60);
  assert.deepEqual(out.sent, []);
});
test('after two fingers, the remaining finger does not move the cursor', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.down(2, 140, 100, 0); r.up(2, 50);
  drag(r, 1, 100, 100, 60, 80, 0); r.up(1, 400);
  assert.deepEqual(out.move, [0, 0]);
});
test('a fresh touch after a two-finger gesture works normally', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.down(2, 140, 100, 0); r.up(1, 50); r.up(2, 50);
  r.down(1, 100, 100, 500); r.up(1, 540);
  assert.deepEqual(out.sent, ['click:rightx1', 'click:leftx1']);
});

// ---- drag ---------------------------------------------------------------------------
test('tap then touch-and-move drags', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.up(1, 50); r.down(1, 100, 100, 150);
  const t = drag(r, 1, 100, 100, 150, 60, 0); r.up(1, t + 10);
  assert.deepEqual(out.sent, ['click:leftx1', 'down:left', 'up:left']);
  assert.ok(out.move[0] > 0);
});
test('drag cancelled by the OS still releases the button', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.up(1, 50); r.down(1, 100, 100, 150);
  drag(r, 1, 100, 100, 150, 60, 0); r.cancel(1, 400);
  assert.deepEqual(out.sent.slice(-1), ['up:left']);
});
test('second finger during a drag releases the button first', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.up(1, 50); r.down(1, 100, 100, 150);
  drag(r, 1, 100, 100, 150, 30, 0, 3); r.down(2, 200, 100, 250);
  assert.deepEqual(out.sent, ['click:leftx1', 'down:left', 'up:left']);
});
test('a drag never leaves the button down, whatever order fingers lift', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.up(1, 50); r.down(1, 100, 100, 150);
  drag(r, 1, 100, 100, 150, 30, 0, 3); r.down(2, 200, 100, 250); r.up(1, 300); r.up(2, 320);
  const downs = out.sent.filter((s) => s === 'down:left').length;
  const ups = out.sent.filter((s) => s === 'up:left').length;
  assert.equal(downs, ups);
});

// ---- robustness ---------------------------------------------------------------------
test('three fingers do nothing', () => {
  const { r, out } = rig(); r.down(1, 0, 0, 0); r.down(2, 10, 0, 0); r.down(3, 20, 0, 0);
  r.move(1, 50, 50, 16); r.up(1, 50); r.up(2, 50); r.up(3, 50);
  assert.deepEqual(out.sent, []); assert.deepEqual(out.move, [0, 0]);
});
test('cancelled touch never clicks', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.cancel(1, 50);
  assert.deepEqual(out.sent, []);
});
test('events for unknown pointers are ignored', () => {
  const { r, out } = rig(); r.up(9, 10); r.move(9, 1, 1, 20); r.cancel(9, 30);
  assert.deepEqual(out.sent, []); assert.equal(r.active, 0);
});
test('duplicate pointerdown for the same id does not double-count fingers', () => {
  const { r, out } = rig(); r.down(1, 100, 100, 0); r.down(1, 100, 100, 5); r.up(1, 60);
  assert.deepEqual(out.sent, ['click:leftx1']); assert.equal(r.active, 0);
});
test('active count tracks fingers', () => {
  const { r } = rig(); r.down(1, 0, 0, 0); r.down(2, 0, 0, 0); assert.equal(r.active, 2);
  r.up(1, 10); assert.equal(r.active, 1); r.cancel(2, 20); assert.equal(r.active, 0);
});

// ---- fuzz: random finger soup never breaks the invariants ------------------------------
function lcg(seed) { let s = seed >>> 0; return () => (s = (s * 1664525 + 1013904223) >>> 0) / 2 ** 32; }
for (let seed = 1; seed <= 25; seed++) {
  test(`fuzz seed ${seed}: button always released, numbers always finite`, () => {
    const rand = lcg(seed); const { r, out } = rig();
    let t = 0; const down = new Set();
    for (let i = 0; i < 400; i++) {
      t += Math.floor(rand() * 120);
      const id = 1 + Math.floor(rand() * 3);
      const x = rand() * 400, y = rand() * 400, a = rand();
      if (a < 0.3 && !down.has(id)) { r.down(id, x, y, t); down.add(id); }
      else if (a < 0.8 && down.has(id)) r.move(id, x, y, t);
      else if (a < 0.95 && down.has(id)) { r.up(id, t); down.delete(id); }
      else if (down.has(id)) { r.cancel(id, t); down.delete(id); }
    }
    for (const id of down) r.up(id, t + 1000);
    assert.equal(out.sent.filter((s) => s === 'down:left').length, out.sent.filter((s) => s === 'up:left').length);
    assert.ok(out.move.every(Number.isFinite) && out.scroll.every(Number.isFinite));
    assert.equal(r.active, 0);
  });
}
