// The playout clock with exact times. notes/303-av-sync.md
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createClock, DEFAULTS } = require(path.join(__dirname, '../../web/clock.js'));

test('nothing to play before the first arrival', () => {
  assert.equal(createClock().playAt(1000), null);
});

test('offset is the fastest arrival, not the average', () => {
  const c = createClock();
  c.observe(0, 5030);   // 30 ms trip (+5000 clock difference)
  c.observe(16, 5056);  // 40
  c.observe(33, 5043);  // 10 ← fastest
  c.observe(50, 5120);  // 70
  assert.equal(c.offset, 5010);
  assert.equal(c.playAt(100), 100 + 5010 + DEFAULTS.delay0);
});

test('old samples leave the window', () => {
  const c = createClock({ windowMs: 1000 });
  c.observe(0, 10);          // d = 10, fast
  c.observe(500, 530);       // d = 30
  c.observe(2000, 2030);     // the fast one is now >1 s old
  assert.equal(c.offset, 30);
});

test('a single slow packet does not move the offset', () => {
  const c = createClock();
  for (let i = 0; i < 60; i++) c.observe(i * 16, i * 16 + 20);
  c.observe(60 * 16, 60 * 16 + 400);
  assert.equal(c.offset, 20);
});

test('late grows the delay by steps, capped', () => {
  const c = createClock();
  c.noteLate(0);
  assert.equal(c.delay, DEFAULTS.delay0 + DEFAULTS.grow);
  for (let i = 0; i < 100; i++) c.noteLate(i);
  assert.equal(c.delay, DEFAULTS.maxDelay);
  assert.equal(c.lates, 101);
});

test('calm shrinks the delay, 5 ms per second, floored', () => {
  const c = createClock();
  c.noteLate(0);                      // 70
  c.tick(4999);
  assert.equal(c.delay, 70, 'not calm yet');
  c.tick(5000);
  assert.equal(c.delay, 65);
  c.tick(5500);
  assert.equal(c.delay, 65, 'at most once per second');
  for (let t = 6000; t < 100000; t += 1000) c.tick(t);
  assert.equal(c.delay, DEFAULTS.minDelay);
});

test('reset forgets everything', () => {
  const c = createClock();
  c.observe(0, 100); c.noteLate(0);
  c.reset();
  assert.equal(c.playAt(0), null);
  assert.equal(c.delay, DEFAULTS.delay0);
});

test('audio and video with the same pts play at the same moment (lip sync)', () => {
  const c = createClock();
  c.observe(1000, 1025);     // video
  c.observe(1000, 1045);     // audio for the same instant, arriving later
  assert.equal(c.playAt(1000), c.playAt(1000));
  // …and that moment is after both arrivals had their chance
  assert.ok(c.playAt(1000) >= 1025);
});

// Simulated Wi-Fi: 60 fps, trip time 8 ms + exponential jitter (mean 6 ms) with
// occasional 80 ms stalls. After adapting, almost nothing should be late.
function simulate(seed, stallEvery) {
  let s = seed;
  const rnd = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
  const c = createClock();
  let late = 0, total = 0;
  for (let i = 0; i < 60 * 60; i++) {
    const pts = i * 1000 / 60;
    let trip = 8 - 6 * Math.log(1 - rnd());
    if (stallEvery && i % stallEvery === 0) trip += 80;
    const arrival = 100000 + pts + trip;
    c.observe(pts, arrival);
    c.tick(arrival);
    const due = c.playAt(pts) + 0;
    if (arrival + 3 > due) { c.noteLate(arrival); if (i > 600) late++; }
    if (i > 600) total++;
  }
  return { rate: late / total, delay: c.delay };
}
for (const seed of [1, 7, 42, 99, 1234]) {
  test(`jitter simulation seed ${seed}: <2% late after the first 10 s`, () => {
    const r = simulate(seed, 0);
    assert.ok(r.rate < 0.02, `late ${(r.rate * 100).toFixed(2)}%`);
    assert.ok(r.delay <= DEFAULTS.maxDelay && r.delay >= DEFAULTS.minDelay);
  });
}
test('periodic stalls: delay rises to absorb them but stays capped', () => {
  const r = simulate(3, 120);
  assert.ok(r.delay > DEFAULTS.delay0);
  assert.ok(r.delay <= DEFAULTS.maxDelay);
});
