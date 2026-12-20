// The playout clock: when should something stamped `pts` (Mac time) be seen or heard
// here? notes/303-av-sync.md. Pure: every time is passed in, nothing is read.
(function (root) {
  'use strict';

  const DEFAULTS = {
    windowMs: 2000,   // how far back to look for the fastest arrival
    delay0: 60,       // starting jitter margin, ms
    minDelay: 30,
    maxDelay: 250,
    grow: 10,         // +ms each time something arrives too late
    shrink: 5,        // -ms per second once things have been calm…
    calmMs: 5000,     // …for this long
  };

  function createClock(options) {
    const o = Object.assign({}, DEFAULTS, options || {});
    let samples = [];            // {t: arrival, d: arrival - pts}, arrival order
    let offset = null;           // min(arrival - pts) over the window
    let delay = o.delay0;
    let lastLate = -Infinity;
    let lastShrink = -Infinity;
    let lates = 0;

    /** Record an arrival. Both in ms; pts on the Mac's clock, arrival on ours. */
    function observe(ptsMs, arrivalMs) {
      const d = arrivalMs - ptsMs;
      samples.push({ t: arrivalMs, d });
      const cut = arrivalMs - o.windowMs;
      let i = 0;
      while (i < samples.length - 1 && samples[i].t < cut) i++;
      if (i) samples = samples.slice(i);
      // The fastest packet shows clock difference + the least network time; slow
      // packets must not drag the offset, so it's the minimum, not the mean.
      let m = Infinity;
      for (const s of samples) if (s.d < m) m = s.d;
      offset = m;
    }

    /** Local time (ms) at which `pts` should play, or null before any arrival. */
    function playAt(ptsMs) {
      return offset === null ? null : ptsMs + offset + delay;
    }

    /** Something missed its time: widen the margin. */
    function noteLate(nowMs) {
      lates++;
      lastLate = nowMs;
      delay = Math.min(o.maxDelay, delay + o.grow);
    }

    /** Call about once per frame. Narrows the margin again once things are calm. */
    function tick(nowMs) {
      if (nowMs - lastLate >= o.calmMs && nowMs - lastShrink >= 1000) {
        lastShrink = nowMs;
        delay = Math.max(o.minDelay, delay - o.shrink);
      }
    }

    function reset() {
      samples = [];
      offset = null;
      delay = o.delay0;
      lastLate = -Infinity;
      lastShrink = -Infinity;
    }

    return {
      observe, playAt, noteLate, tick, reset,
      get delay() { return delay; },
      get offset() { return offset; },
      get lates() { return lates; },
    };
  }

  const api = { createClock, DEFAULTS };
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.CouchviewClock = api;
})(typeof window !== 'undefined' ? window : globalThis);
