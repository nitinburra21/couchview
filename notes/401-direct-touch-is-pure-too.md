---
id: 401
title: Direct touch is a pure function too — a hold fires on tick(t)
summary: touch.js owns no timer; the page calls tick(now) every frame, so a 450 ms hold is testable with exact timestamps in Node, like couchpad's gestures.js.
tags: [build-log, input]
gate: 4
status: approved
created: 2026-09-25
---

# Direct touch is a pure function too — a hold fires on tick(t)

A hold is "nothing happened for 450 ms", and "nothing happened" can't be spotted
from events alone. The usual fix is a `setTimeout` inside the recogniser. That
makes it depend on the real clock and untestable without fake timers.

Instead, `touch.js` exposes `tick(t)`. The page's animation loop calls it about
every 16 ms while a finger is down, and tests call it with any time they like.
The hold fires on the first tick at or after `t0 + 450`, so it fires up to one
frame late, which is invisible. This keeps the rule [[214-reuse-couchpads-gesture-recogniser|couchpad]]
established: **input logic takes time as an argument and never reads a clock.**

General principle: when logic needs "after X ms", pass the time in and poll it,
rather than hiding a timer inside. A timer is a side effect. A `tick` is a function call.

**Up:** [[000-graph]]

**Links:** [[111-touch-modes]] · [[214-reuse-couchpads-gesture-recogniser]] · [[500-test-strategy]] · [[116-phone-page-layout]]
