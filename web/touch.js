// Direct touch: the picture behaves like a touch screen. Contract:
// notes/111-touch-modes.md. Pure like couchpad's gestures.js — time is passed in, and
// `tick(t)` is how a hold fires without the recogniser owning a timer
// (notes/401-direct-touch-is-pure-too.md).
(function (root) {
  'use strict';

  const DEFAULTS = {
    tapMs: 350,      // longer than a trackpad tap: touching a target is slower
    holdMs: 450,     // still this long = hold (right-click, or the start of a drag)
    slop: 10,        // px a finger may wander and still be "still"
    doubleMs: 300,
    nearPx: 40,
  };

  /**
   * out.send(msg)                 discrete message, send now, in order
   * out.scrollAt(fx, fy, dx, dy)  finger scroll in screen px; caller coalesces + scales
   * out.drag(fx, fy)              drag position; caller coalesces
   * out.pinch('start'|'move'|'end', a, b)   two-finger view change (local only)
   * out.hint(kind, x, y)          visual feedback: 'hold'
   * map(x, y) → {x, y}            screen px → fraction of the picture
   */
  function createDirect(out, map, options) {
    const o = Object.assign({}, DEFAULTS, options || {});
    const pts = new Map();
    let g = null;
    let lastTap = { t: -Infinity, x: 0, y: 0 };

    function two() {
      const [a, b] = [...pts.values()];
      return [{ x: a.x, y: a.y }, { x: b.x, y: b.y }];
    }

    function down(id, x, y, t) {
      pts.set(id, { x, y });
      if (pts.size === 1) {
        g = {
          kind: 'one', t0: t, x0: x, y0: y, x, y,
          moved: false, held: false, dragging: false,
          armed: t - lastTap.t < o.doubleMs && Math.hypot(x - lastTap.x, y - lastTap.y) < o.nearPx,
        };
      } else if (pts.size === 2) {
        if (g && g.kind === 'one' && g.dragging) {
          const p = map(g.x, g.y);
          out.send({ t: 'release', x: p.x, y: p.y });
        }
        g = { kind: 'two' };
        const [a, b] = two();
        out.pinch('start', a, b);
      } else {
        if (g && g.kind === 'two') out.pinch('end');
        g = { kind: 'many' };
      }
    }

    function move(id, x, y, t) {
      const p = pts.get(id);
      if (!p || !g) return;
      const dx = x - p.x, dy = y - p.y;
      p.x = x; p.y = y;
      if (g.kind === 'one') {
        g.x = x; g.y = y;
        if (!g.moved && Math.hypot(x - g.x0, y - g.y0) > o.slop) {
          g.moved = true;
          if (g.held) {
            // Hold, then move = drag from where the finger first landed.
            g.dragging = true;
            const s = map(g.x0, g.y0);
            out.send({ t: 'press', x: s.x, y: s.y });
          }
        }
        if (g.moved) {
          if (g.dragging) {
            const q = map(x, y);
            out.drag(q.x, q.y);
          } else {
            // Scroll where the finger started: that's the content being pushed.
            const s = map(g.x0, g.y0);
            out.scrollAt(s.x, s.y, dx, dy);
          }
        }
      } else if (g.kind === 'two' && pts.size === 2) {
        const [a, b] = two();
        out.pinch('move', a, b);
      }
    }

    function up(id, t, cancelled) {
      if (!pts.has(id)) return;
      pts.delete(id);
      if (!g) return;
      if (g.kind === 'one') {
        const s = map(g.x0, g.y0);
        if (g.dragging) {
          const q = map(g.x, g.y);
          out.send({ t: 'release', x: q.x, y: q.y });
        } else if (!cancelled && !g.moved) {
          if (g.held) {
            out.send({ t: 'tap', x: s.x, y: s.y, b: 'right', n: 1 });
            lastTap = { t: -Infinity, x: 0, y: 0 };
          } else if (g.armed) {
            out.send({ t: 'tap', x: s.x, y: s.y, b: 'left', n: 2 });
            lastTap = { t: -Infinity, x: 0, y: 0 };
          } else {
            out.send({ t: 'tap', x: s.x, y: s.y, b: 'left', n: 1 });
            lastTap = { t, x: g.x0, y: g.y0 };
          }
        }
        g = null;
      } else if (g.kind === 'two') {
        out.pinch('end');
        // The finger left behind must not turn into a scroll.
        g = pts.size ? { kind: 'many' } : null;
      } else if (g.kind === 'many' && pts.size === 0) {
        g = null;
      }
    }

    /** Call ~every frame while a finger is down; fires the hold. */
    function tick(t) {
      if (g && g.kind === 'one' && !g.moved && !g.held && t - g.t0 >= o.holdMs) {
        g.held = true;
        out.hint('hold', g.x0, g.y0);
      }
    }

    return {
      down, move, tick,
      up: (id, t) => up(id, t, false),
      cancel: (id, t) => up(id, t, true),
      get active() { return pts.size; },
    };
  }

  const api = { createDirect, DEFAULTS };
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.CouchviewTouch = api;
})(typeof window !== 'undefined' ? window : globalThis);
