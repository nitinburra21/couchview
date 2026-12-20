---
id: 111
title: Touch modes — direct and trackpad
summary: Direct mode treats the picture like a touch screen (tap there = click there); trackpad mode is couchpad; two fingers always zoom/pan the picture in direct mode.
tags: [requirements, input]
gate: 3
status: approved
created: 2026-09-25
---

# Touch modes — direct and trackpad

**Direct touch (default).** The picture behaves like a touch screen, the way
iPad apps do:

| Gesture | Mac result | Message ([[112-wire-protocol]]) |
|---|---|---|
| tap | click at that point | `tap n=1` |
| second tap within 300 ms, nearby | double-click there | `tap n=2` |
| hold still 450 ms, lift | right-click there | `tap b=right` |
| hold 450 ms, then move | drag from there | `press` · `drag`… · `release` |
| one finger swipes (before 450 ms) | scroll under that point | `scroll-at` |
| two fingers | **zoom/pan the picture on the phone**, nothing sent | — |

The phone sends positions as **fractions of the picture** (0–1), not pixels.
The Mac multiplies by its own display bounds, so Retina scale, the phone's zoom
and letterboxing never cross the wire ([[212-why-cgevent-from-swift]]). The
recogniser is pure, as in couchpad: time is passed in, and a `tick(t)` call
fires the hold ([[401-direct-touch-is-pure-too]]).

**Trackpad** is couchpad's [[214-reuse-couchpads-gesture-recogniser|gestures.js]]:
move, tap, two-finger tap = right-click, two-finger scroll, tap-then-drag. Use
it when fingers would cover what you're clicking. It's also better for
precise work when zoomed out.

**Up:** [[000-graph]]

**Links:** [[112-wire-protocol]] · [[212-why-cgevent-from-swift]] · [[214-reuse-couchpads-gesture-recogniser]] · [[116-phone-page-layout]] · [[401-direct-touch-is-pure-too]]
