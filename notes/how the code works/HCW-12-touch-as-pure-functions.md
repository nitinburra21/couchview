---
id: HCW-12
title: Touch as pure functions
summary: touch.js, gestures.js and view.js take events and times in and give intentions out — no DOM, no clock, no network — so every rule is tested with exact timestamps in Node.
tags: [hcw, web, input]
gate: 7
status: approved
created: 2026-09-25
---

# Touch as pure functions

**What it is.** Three modules with no DOM access:
- `touch.js`, **direct mode** ([[111-touch-modes]]): one finger down → watch it.
  Lifts early and still = `tap`; within 300 ms and 40 px of the last tap = `tap n=2`;
  still for 450 ms = hold, then lift = right-click, or move = `press`/`drag`/`release`;
  moves early = scroll *at where it started*. Two fingers = pinch the **view**,
  and nothing goes to the Mac. The hold fires via `tick(t)`
  ([[401-direct-touch-is-pure-too]]).
- `gestures.js`, **trackpad mode**: couchpad's recogniser, copied byte for byte
  with its 79 tests ([[214-reuse-couchpads-gesture-recogniser]]).
- `view.js`: the picture's transform, `screen = (ox + u·k, oy + v·k)`. Fit =
  largest `k` that shows it all. A pinch scales `k` by the change in finger
  spread, and moves `ox, oy` so the picture point under the fingers' midpoint
  stays under it. `toPicture()` inverts the transform for taps.

**Why pure.** A gesture is a function of *(touches, times)*. Keep it that way
and a 3,000-sequence fuzz test can prove "every press gets a release". The DOM
glue in `app.js` only forwards pointer events and coalesces continuous output
to one message per frame.

**Bugs this caught:** [[501-the-first-picture-was-a-16x-close-up]] (derived zoom
from an unfitted start) and [[503-nan-poisoned-the-view]] (`Math.max` lets NaN through).

**General principle.** Put the rules in pure functions and the side effects at
the edges. Time is an input, not something a function looks up.

**Up:** [[000-graph]]

**Links:** [[111-touch-modes]] · [[401-direct-touch-is-pure-too]] · [[214-reuse-couchpads-gesture-recogniser]] · [[501-the-first-picture-was-a-16x-close-up]] · [[HCW-11-injecting-input-with-cgevent]]
