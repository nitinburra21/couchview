---
id: 408
title: Testing the whole pipeline without permissions
summary: Three switches make the real app testable end to end with no grants and no iPhone — --test-pattern for the screen, COUCHVIEW_RECORD_INPUT=1 for the mouse, --dev-http for the certificate — driven by a headless Chromium.
tags: [build-log, testing]
gate: 4
status: approved
created: 2026-09-25
---

# Testing the whole pipeline without permissions

Each boundary that needs a human or a permission gets a stand-in, and
everything between the boundaries runs for real:

| Boundary | Real thing | Stand-in |
|---|---|---|
| the screen | ScreenCaptureKit + Screen Recording | `--test-pattern`: moving bars, frame counter, a flash with each beep |
| the mouse | CGEvent + Accessibility | `COUCHVIEW_RECORD_INPUT=1`: prints each command |
| the certificate | the local CA trusted on an iPhone | `--dev-http`: loopback, where browsers count HTTP as secure |
| the iPhone | Safari | headless Brave/Chrome driven over the DevTools protocol |

`Tests/e2e/browser.mjs` uses all four. The real encoder, server, protocol,
WebCodecs decoder, playout clock, touch recogniser and view maths run in
between. The result: a decoded frame screenshot, taps landing at exactly
(0.5, 0.5), and "stopped" shown on the phone after Ctrl-C. It is how bug
[[501-the-first-picture-was-a-16x-close-up]] was found.

What stays manual: [[507-manual-test-checklist]].

**Up:** [[000-graph]]

**Links:** [[500-test-strategy]] · [[113-launch-contract]] · [[207-secure-context-forces-https-on-the-lan]] · [[507-manual-test-checklist]] · [[501-the-first-picture-was-a-16x-close-up]]
