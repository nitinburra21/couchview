---
id: 501
title: The first picture was a 16× close-up
summary: view.js derived zoom from k ÷ fitScale, and its initial k had never been fitted, so the first real picture inherited a zoom of 16; zoom is now stored state. Class — derived state computed from an uninitialised base.
tags: [testing, bug, ui]
gate: 5
status: approved
created: 2026-09-25
---

# The first picture was a 16× close-up

**Symptom.** The headless-browser screenshot was a flat dark rectangle. The
stream was decoding at 58 fps, but the canvas was showing a 16× blow-up of one
corner. Taps also missed, because the "centre of the picture" was off-screen.

**Cause.** `resize()` kept the user's zoom across resizes by computing
`zoom = k / fitScale()`. On the very first call, `k` was still its initial `1`,
and the view's placeholder picture (16×9 in a 1×1 screen) gave
`fitScale() = 1/16`. That made "zoom" 16, which was then faithfully preserved
onto the real 1920×1080 picture.

**Fix.** Zoom is **stored** (`z = 1` at start, changed only by a pinch or
`fit()`), and `k` is derived from it, the opposite direction. There's a
regression test in `view.test.cjs`.

**Class: derived state computed from a base that was never initialised.**
When two quantities define each other, store the one the *user* controls and
derive the other. Never derive user intent from a value that could be a placeholder.

**Up:** [[000-graph]]

**Links:** [[500-test-strategy]] · [[111-touch-modes]] · [[408-testing-without-permissions]] · [[503-nan-poisoned-the-view]]
