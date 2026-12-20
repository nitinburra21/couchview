// Fit, zoom, pan, and finger → picture fraction. notes/111-touch-modes.md
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createView, MAX_ZOOM } = require(path.join(__dirname, '../../web/view.js'));

const near = (a, b, eps = 1e-6) => Math.abs(a - b) < eps;

const screens = [[844, 390], [390, 844], [1180, 820], [375, 667], [2000, 100], [100, 2000], [1, 1]];
const pictures = [[2560, 1440], [2560, 1664], [1920, 1080], [3440, 1440], [1080, 1920], [2, 2]];
for (const [W, H] of screens) {
  for (const [w, h] of pictures) {
    test(`fit ${w}×${h} into ${W}×${H}: centred, whole picture visible, corners map to 0 and 1`, () => {
      const v = createView();
      v.resize(W, H, w, h);
      const { k, ox, oy } = v.transform;
      assert.ok(w * k <= W + 1e-6 && h * k <= H + 1e-6);
      assert.ok(near(w * k, W, 1e-6) || near(h * k, H, 1e-6), 'touches two edges');
      assert.ok(near(ox, (W - w * k) / 2) && near(oy, (H - h * k) / 2));
      const tl = v.toPicture(ox, oy), br = v.toPicture(ox + w * k, oy + h * k), c = v.toPicture(W / 2, H / 2);
      assert.ok(near(tl.x, 0) && near(tl.y, 0) && near(br.x, 1) && near(br.y, 1));
      assert.ok(near(c.x, 0.5) && near(c.y, 0.5));
      assert.equal(v.zoom, 1);
    });
  }
}

test('regression: first real picture after the placeholder is fitted, not 16× (bug 501)', () => {
  const v = createView();
  v.resize(844, 309, 16, 9);
  v.resize(844, 309, 1920, 1080);
  assert.equal(v.zoom, 1);
  assert.ok(near(v.transform.k, 309 / 1080));
});

test('outside the picture is clamped and flagged', () => {
  const v = createView();
  v.resize(844, 390, 1920, 1080);            // letterboxed left/right
  const p = v.toPicture(1, 195);
  assert.equal(p.inside, false);
  assert.equal(p.x, 0);
  const q = v.toPicture(843, 195);
  assert.equal(q.x, 1);
});

test('pinch out zooms, and the point under the fingers stays under them', () => {
  const v = createView();
  v.resize(844, 390, 1920, 1080);
  const before = v.toPicture(500, 200);
  v.pinchStart({ x: 450, y: 200 }, { x: 550, y: 200 });
  v.pinchMove({ x: 400, y: 200 }, { x: 600, y: 200 });   // spread doubles
  v.pinchEnd();
  assert.ok(near(v.zoom, 2, 1e-9));
  const after = v.toPicture(500, 200);
  assert.ok(near(before.x, after.x, 1e-9) && near(before.y, after.y, 1e-9));
});

test('zoom is capped at MAX_ZOOM and floored at fit', () => {
  const v = createView();
  v.resize(844, 390, 1920, 1080);
  v.pinchStart({ x: 420, y: 200 }, { x: 424, y: 200 });
  v.pinchMove({ x: 0, y: 200 }, { x: 844, y: 200 });
  assert.ok(near(v.zoom, MAX_ZOOM));
  v.pinchMove({ x: 421, y: 200 }, { x: 422, y: 200 });
  assert.ok(near(v.zoom, 1));
});

test('zoomed in, the picture always covers the screen (no black gap at an edge)', () => {
  const v = createView();
  v.resize(844, 390, 1920, 1080);
  v.pinchStart({ x: 100, y: 100 }, { x: 200, y: 100 });
  v.pinchMove({ x: 100, y: 100 }, { x: 600, y: 100 });    // 5×, then drag far right
  v.pinchMove({ x: 3000, y: 900 }, { x: 3500, y: 900 });
  const { k, ox, oy } = v.transform;
  assert.ok(ox <= 0 && ox + 1920 * k >= 844 - 1e-6);
  assert.ok(oy <= 0 && oy + 1080 * k >= 390 - 1e-6);
});

test('rotating the phone keeps the zoom', () => {
  const v = createView();
  v.resize(844, 390, 1920, 1080);
  v.pinchStart({ x: 400, y: 200 }, { x: 440, y: 200 });
  v.pinchMove({ x: 380, y: 200 }, { x: 460, y: 200 });
  const z = v.zoom;
  v.resize(390, 844);
  assert.ok(near(v.zoom, z));
});

test('fit() resets', () => {
  const v = createView();
  v.resize(844, 390, 1920, 1080);
  v.pinchStart({ x: 400, y: 200 }, { x: 440, y: 200 });
  v.pinchMove({ x: 300, y: 200 }, { x: 540, y: 200 });
  v.fit();
  assert.equal(v.zoom, 1);
});

test('degenerate sizes never produce NaN', () => {
  const v = createView();
  v.resize(0, 0, 0, 0);
  v.resize(-5, NaN, 1920, 1080);
  const p = v.toPicture(10, 10);
  assert.ok(Number.isFinite(p.x) && Number.isFinite(p.y));
});
