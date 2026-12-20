---
id: 503
title: NaN poisoned the view
summary: view.resize guarded sizes with Math.max(1, x), but Math.max(1, NaN) is NaN, so one bad size made every later coordinate NaN. Class — guards that NaN slips through.
tags: [testing, bug, ui]
gate: 5
status: approved
created: 2026-09-25
---

# NaN poisoned the view

**Symptom.** The "degenerate sizes never produce NaN" test failed. After
`resize(-5, NaN, …)`, `toPicture` returned `{x: NaN, y: NaN}`. A tap would
have sent `NaN`, JSON would have turned that into `null`, and the Mac would
have dropped it. So the page would silently stop clicking until reloaded.

**Cause.** `W = Math.max(1, screenW)` looks like a floor, but `Math.max`
returns NaN if *any* argument is NaN. And NaN never fixes itself: every value
computed from it is NaN too.

**Fix.** `W = screenW > 0 ? screenW : 1`. Every comparison with NaN is false,
so NaN falls to the default. The same shape is in Swift's `Command.number`
(`isFinite`) and `PCM.toInt16`.

**Class: a guard that NaN slips through.** `max`/`min`/`clamp` don't filter NaN.
A comparison that must be *true* to pass does.

**Up:** [[000-graph]]

**Links:** [[500-test-strategy]] · [[501-the-first-picture-was-a-16x-close-up]] · [[111-touch-modes]]
