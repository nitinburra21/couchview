// The gesture recogniser: touches in, trackpad intentions out. Pure — no DOM, no
// clock, no network — so it can be tested with exact timestamps in Node.
// Copied unchanged from couchpad (src/couchpad/web/phone/gestures.js, 2026-09-25) —
// couchview's trackpad mode. Why copied, not shared: notes/214-reuse-couchpads-gesture-recogniser.md
(function (root) {
  'use strict';

  const DEFAULTS = {
    tapMs: 200,       // a touch shorter than this, that didn't move, is a tap
    twoTapMs: 260,    // two-finger taps are a little slower in practice
    slop: 8,          // px a finger may wander and still count as a tap
    doubleMs: 300,    // second tap within this = double-click, or the start of a drag
    nearPx: 40,       // ...and this close to the first tap
    scrollGain: 1.4,
  };

  // Pointer acceleration: a slow finger is precise, a fast flick goes far.
  function gain(speed, dist, dt) {
    const v = dt > 0 ? dist / dt : 0;  // px per ms
    return speed * Math.min(0.55 + v * 1.1, 3.2);
  }

  /**
   * out.move(dx, dy)    — cursor movement, to be coalesced by the caller
   * out.scroll(dx, dy)  — scroll movement, to be coalesced by the caller
   * out.send(msg)       — a discrete message (click/down/up) to send now, in order
   * settings            — live object: { speed, invert }
   */
  function createRecogniser(out, settings, options) {
    const o = Object.assign({}, DEFAULTS, options || {});
    const pts = new Map();        // pointerId → {x, y, t}
    let g = null;                 // the gesture in progress
    let lastTap = { t: -Infinity, x: 0, y: 0 };

    function centroid() {
      let x = 0, y = 0;
      for (const p of pts.values()) { x += p.x; y += p.y; }
      return { x: x / pts.size, y: y / pts.size };
    }

    function down(id, x, y, t) {
      pts.set(id, { x, y, t });
      if (pts.size === 1) {
        const near = Math.hypot(x - lastTap.x, y - lastTap.y) < o.nearPx;
        g = {
          kind: 'one', t0: t, x0: x, y0: y, moved: false, dragging: false,
          armed: t - lastTap.t < o.doubleMs && near,
        };
      } else if (pts.size === 2) {
        if (g && g.dragging) out.send({ t: 'up', b: 'left' });
        const c = centroid();
        g = { kind: 'two', t0: t, x0: c.x, y0: c.y, cx: c.x, cy: c.y, moved: false };
      } else {
        g = { kind: 'many' };  // three or more fingers: ignored until all lift
      }
    }

    function move(id, x, y, t) {
      const p = pts.get(id);
      if (!p || !g) return;
      const dx = x - p.x, dy = y - p.y, dt = t - p.t;
      p.x = x; p.y = y; p.t = t;

      if (g.kind === 'one') {
        if (!g.moved && Math.hypot(x - g.x0, y - g.y0) > o.slop) {
          g.moved = true;
          if (g.armed) {
            g.dragging = true;
            lastTap = { t: -Infinity, x: 0, y: 0 };
            out.send({ t: 'down', b: 'left' });
          }
        }
        if (g.moved) {
          const k = gain(settings.speed, Math.hypot(dx, dy), dt);
          out.move(dx * k, dy * k);
        }
      } else if (g.kind === 'two') {
        const c = centroid();
        const cdx = c.x - g.cx, cdy = c.y - g.cy;
        g.cx = c.x; g.cy = c.y;
        if (!g.moved && Math.hypot(c.x - g.x0, c.y - g.y0) > o.slop) g.moved = true;
        if (g.moved) {
          const dir = settings.invert ? -1 : 1;
          out.scroll(cdx * o.scrollGain * dir, cdy * o.scrollGain * dir);
        }
      }
    }

    function up(id, t, cancelled) {
      if (!pts.has(id)) return;
      pts.delete(id);
      if (!g) return;

      if (g.kind === 'one') {
        if (g.dragging) {
          out.send({ t: 'up', b: 'left' });
        } else if (!cancelled && !g.moved && t - g.t0 < o.tapMs) {
          if (g.armed) {
            out.send({ t: 'click', b: 'left', n: 2 });
            lastTap = { t: -Infinity, x: 0, y: 0 };
          } else {
            out.send({ t: 'click', b: 'left', n: 1 });
            lastTap = { t, x: g.x0, y: g.y0 };
          }
        }
        g = null;
      } else if (g.kind === 'two' && pts.size <= 1) {
        if (!cancelled && !g.moved && t - g.t0 < o.twoTapMs) {
          out.send({ t: 'click', b: 'right', n: 1 });
        }
        // The finger still down must not suddenly become a cursor move.
        g = pts.size ? { kind: 'many' } : null;
      } else if (g.kind === 'many' && pts.size === 0) {
        g = null;
      }
    }

    return {
      down,
      move,
      up: (id, t) => up(id, t, false),
      cancel: (id, t) => up(id, t, true),
      get active() { return pts.size; },
    };
  }

  const api = { createRecogniser, gain, DEFAULTS };
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.CouchpadGestures = api;
})(typeof window !== 'undefined' ? window : globalThis);
