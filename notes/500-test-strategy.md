---
id: 500
title: Test strategy
summary: 476 cases in four layers — Swift core (202), page JS (184), protocol/network attacks on the real server (76), real-browser end to end (14) — plus ~57,000 seeded fuzz operations; macOS and the iPhone are stood in for, then checked by hand.
tags: [testing]
gate: 5
status: approved
created: 2026-09-25
---

# Test strategy

`scripts/test.sh` runs all four layers. Each layer tests what the one below can't:

| Layer | Cases | What it proves |
|---|---|---|
| Swift `CouchviewCore` (swift-testing) | 202 | parsing, clamping, the drop-to-keyframe policy, mailbox ordering under 8 threads, geometry, tokens, the CA, **Apple's own trust engine** accepting `.local` and refusing `www.apple.com` |
| page JS (`node --test`) | 184 | golden wire bytes shared with Swift, playout clock under simulated Wi-Fi jitter, zoom/pan maths over 42 screen×picture pairs, direct touch, and couchpad's 79 gesture tests on the copy |
| protocol (`Tests/e2e/protocol.mjs`) | 76 | the real server: every auth failure, 19 hostile messages, a 5,000-message burst in order, newest-wins, release-all on drop, a **stalled phone** (bounded memory, keyframe restart), socket junk, TLS refusals, exit codes |
| browser (`Tests/e2e/browser.mjs`) | 14 | a real Chromium decoding with WebCodecs at ~58 fps, taps landing at exactly (0.5, 0.5), swipe → scroll, hold → right-click, Stop → "stopped" |

Fuzzing is seeded, so any failure can be replayed: 4,000 inputs to
`Command.parse`, 5,000 buffers to `wire.js`, 3,000 random touch sequences
("every press has a release"), and 8 × 5,000 mailbox operations.

**Stand-ins** make the real app testable without permissions or an iPhone
([[408-testing-without-permissions]]). **Real bugs found:**
[[501-the-first-picture-was-a-16x-close-up]] ·
[[502-deep-json-crashed-the-app-before-auth]] ·
[[503-nan-poisoned-the-view]] · [[504-capture-errors-were-swallowed]]. The
[[505-a-test-client-shared-a-connection-pool]] lesson was about the tests
themselves. What only real hands can check: [[507-manual-test-checklist]].

**Up:** [[000-graph]]

**Links:** [[408-testing-without-permissions]] · [[117-nonfunctional-requirements]] · [[112-wire-protocol]] · [[507-manual-test-checklist]] · [[502-deep-json-crashed-the-app-before-auth]]
