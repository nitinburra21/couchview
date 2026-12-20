---
id: 117
title: Non-functional requirements
summary: ~100 ms glass-to-glass on 5 GHz Wi-Fi, 60 fps, 1440p, 20 Mbps default, <15% CPU, no unbounded queues, nothing stays pressed, uncrashable by input.
tags: [requirements, quality]
gate: 3
status: approved
created: 2026-09-25
---

# Non-functional requirements

| # | Requirement | How it's kept |
|---|---|---|
| N1 | Glass-to-glass latency around 100 ms on 5 GHz Wi-Fi | no B-frames, playout delay 30–250 ms that adapts ([[303-av-sync]]) |
| N2 | 60 fps when the screen moves, ~0 bandwidth when it doesn't | ScreenCaptureKit only delivers changes ([[203-why-screencapturekit]]) |
| N3 | Native size up to 2560 px wide | anything wider is scaled down on capture |
| N4 | Mac CPU under ~15% while streaming | hardware encoding ([[204-why-videotoolbox-h264]]) |
| N5 | **No queue grows without limit**, anywhere | drop-to-keyframe on both ends ([[305-backpressure-and-keyframes]]) |
| N6 | Nothing stays pressed after a disconnect | release-all on every session end ([[304-pairing-and-auth]]) |
| N7 | No message can crash the Mac side | drop-don't-crash ([[112-wire-protocol]]), fuzz tests ([[500-test-strategy]]) |
| N8 | Lip sync within ±45 ms | one clock for audio and video ([[303-av-sync]]) |

**Up:** [[000-graph]]

**Links:** [[303-av-sync]] · [[305-backpressure-and-keyframes]] · [[204-why-videotoolbox-h264]] · [[112-wire-protocol]] · [[500-test-strategy]]
