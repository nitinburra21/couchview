// Where the picture sits on the phone's screen: fit, zoom and pan, and the reverse —
// which fraction of the picture is under a finger. notes/111-touch-modes.md. Pure.
(function (root) {
  'use strict';

  const MAX_ZOOM = 8;

  /** screen = (ox + u·k, oy + v·k) for picture pixel (u, v). */
  function createView() {
    let W = 1, H = 1, w = 16, h = 9;
    // Zoom is stored, never derived from k: deriving it from a state that was never
    // fitted once turned the first picture into a 16× close-up (notes/501-...).
    let z = 1;
    let k = 1, ox = 0, oy = 0;
    let pinch = null;

    function fitScale() { return Math.min(W / w, H / h); }

    function fit() {
      z = 1;
      k = fitScale();
      ox = (W - w * k) / 2;
      oy = (H - h * k) / 2;
    }

    /** Keep the picture covering the screen along any axis where it's larger; centred otherwise. */
    function contain() {
      const pw = w * k, ph = h * k;
      ox = pw <= W ? (W - pw) / 2 : Math.min(0, Math.max(W - pw, ox));
      oy = ph <= H ? (H - ph) / 2 : Math.min(0, Math.max(H - ph, oy));
    }

    function resize(screenW, screenH, picW, picH) {
      // `x > 0` is false for NaN; Math.max(1, NaN) would be NaN and poison everything.
      W = screenW > 0 ? screenW : 1; H = screenH > 0 ? screenH : 1;
      if (picW > 0 && picH > 0) { w = picW; h = picH; }
      if (z <= 1) { fit(); return; }
      k = fitScale() * z;
      contain();
    }

    function mid(a, b) { return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 }; }
    function dist(a, b) { return Math.hypot(a.x - b.x, a.y - b.y) || 1; }

    function pinchStart(a, b) {
      pinch = { k0: k, d0: dist(a, b), m0: mid(a, b), u: (mid(a, b).x - ox) / k, v: (mid(a, b).y - oy) / k };
    }

    /** Two fingers moved: scale by their spread, and keep the picture point that was
     *  under their midpoint under the new midpoint (so pinch also pans). */
    function pinchMove(a, b) {
      if (!pinch) return;
      const f = fitScale();
      k = Math.min(f * MAX_ZOOM, Math.max(f, pinch.k0 * dist(a, b) / pinch.d0));
      z = k / f;
      const m = mid(a, b);
      ox = m.x - pinch.u * k;
      oy = m.y - pinch.v * k;
      contain();
    }

    function pinchEnd() { pinch = null; }

    /** Screen point → fraction of the picture (clamped), plus whether it was inside. */
    function toPicture(x, y) {
      const fx = (x - ox) / (w * k), fy = (y - oy) / (h * k);
      return {
        x: Math.min(1, Math.max(0, fx)),
        y: Math.min(1, Math.max(0, fy)),
        inside: fx >= 0 && fx <= 1 && fy >= 0 && fy <= 1,
      };
    }

    return {
      resize, fit, pinchStart, pinchMove, pinchEnd, toPicture,
      /** Screen px per picture px — used to make scrolling follow the finger. */
      get scale() { return k; },
      get zoom() { return z; },
      get transform() { return { k, ox, oy }; },
    };
  }

  const api = { createView, MAX_ZOOM };
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.CouchviewView = api;
})(typeof window !== 'undefined' ? window : globalThis);
