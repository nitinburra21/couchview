// web/wire.js against the golden bytes the Swift side also checks, plus hostile input.
// notes/112-wire-protocol.md · notes/500-test-strategy.md
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { parse } = require(path.join(__dirname, '../../web/wire.js'));
const golden = require(path.join(__dirname, '../fixtures/wire-golden.json'));

const buf = (hex) => { const b = Buffer.from(hex, 'hex'); return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); };
const bytes = (arr) => new Uint8Array(arr).buffer;

test('golden config', () => {
  const m = parse(buf(golden.config.hex));
  assert.equal(m.kind, 'config');
  assert.equal(m.width, 1920); assert.equal(m.height, 1080);
  assert.equal(m.codec, 'avc1.64002a');
  assert.deepEqual([...m.description], golden.config.avcC);
});

test('golden video', () => {
  const m = parse(buf(golden.video.hex));
  assert.equal(m.kind, 'video'); assert.equal(m.key, true); assert.equal(m.pts, 1234567);
  assert.deepEqual([...m.data], golden.video.data);
});

test('golden audio, negative pts and extreme samples', () => {
  const m = parse(buf(golden.audio.hex));
  assert.equal(m.kind, 'audio'); assert.equal(m.pts, -5); assert.equal(m.rate, 48000);
  assert.equal(m.channels, 2); assert.equal(m.frames, 2);
  assert.deepEqual([...m.pcm], golden.audio.pcm);
});

test('delta frame flag', () => {
  const b = new Uint8Array(buf(golden.video.hex)); b[1] = 0;
  assert.equal(parse(b.buffer).key, false);
});

test('large pts survive (days of uptime in µs)', () => {
  const b = Buffer.alloc(12); b[0] = 2; b[1] = 1; b.writeBigInt64LE(86400n * 400n * 1000000n, 2);
  assert.equal(parse(b.buffer.slice(b.byteOffset, b.byteOffset + 12)).pts, 86400 * 400 * 1e6);
});

const hostile = {
  'empty': bytes([]),
  'unknown type 0': bytes([0, 1, 2, 3]),
  'unknown type 9': bytes([9, 1, 2, 3]),
  'config too short': bytes([1, 0, 0]),
  'config codec runs past end': bytes([1, 0x80, 7, 0x38, 4, 200, 97]),
  'config bad codec string': (() => { const c = Buffer.from('avc1.XYZ<>!'); return bytes([1, 0x80, 7, 0x38, 4, c.length, ...c, 1, 2, 3, 4, 5, 6, 7]); })(),
  'config codec is not avc1': (() => { const c = Buffer.from('hvc1.1.6.L'); return bytes([1, 0x80, 7, 0x38, 4, c.length, ...c, 1, 2, 3, 4, 5, 6, 7]); })(),
  'config with no avcC': (() => { const c = Buffer.from('avc1.64002a'); return bytes([1, 0x80, 7, 0x38, 4, c.length, ...c]); })(),
  'video header only (no data)': bytes([2, 1, 0, 0, 0, 0, 0, 0, 0, 0]),
  'video short': bytes([2, 1, 0]),
  'audio short': bytes([3, 2, 0, 0]),
  'audio zero channels': bytes([3, 0, 0, 0, 0x80, 0xbb, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0]),
  'audio nine channels': bytes([3, 9, 0, 0, 0x80, 0xbb, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0]),
  'audio silly rate': bytes([3, 2, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0]),
  'audio odd sample count for stereo': bytes([3, 2, 0, 0, 0x80, 0xbb, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0]),
};
for (const [name, b] of Object.entries(hostile)) {
  test(`rejects: ${name}`, () => assert.equal(parse(b), null));
}

test('rejects non-ArrayBuffers', () => {
  for (const x of [null, undefined, 'x', 42, {}, [1, 2], new Uint8Array(3)]) assert.equal(parse(x), null);
});

test('fuzz: 5000 random buffers never throw and results are well-formed', () => {
  let seed = 12345;
  const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; };
  for (let i = 0; i < 5000; i++) {
    const n = Math.floor(rnd() * 64);
    const b = new Uint8Array(n);
    for (let j = 0; j < n; j++) b[j] = Math.floor(rnd() * 256);
    if (n && rnd() < 0.7) b[0] = 1 + Math.floor(rnd() * 3);
    const m = parse(b.buffer);
    if (m) {
      assert.ok(['config', 'video', 'audio'].includes(m.kind));
      if (m.kind === 'audio') assert.equal(m.pcm.length, m.frames * m.channels);
      if (m.kind === 'config') assert.match(m.codec, /^avc1\.[0-9a-f]{6}$/);
    }
  }
});
