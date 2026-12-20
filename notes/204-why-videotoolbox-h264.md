---
id: 204
title: Why VideoToolbox H.264 (and not HEVC, not software)
summary: The M4's hardware encoder does 1440p60 at almost no CPU; H.264 because bandwidth is free on a LAN and every Safari decodes it.
tags: [stack, decision, video]
gate: 2
status: approved
created: 2026-09-25
---

# Why VideoToolbox H.264 (and not HEVC, not software)

VideoToolbox is the API for the M4's dedicated media engine. It encodes 2560×1440
at 60 fps in real time with almost no CPU, which keeps the fans quiet during a
movie. A software encoder such as libx264 would use several cores to do the same work.

The settings that make it real-time: `RealTime = true`, **no B-frames**
(`AllowFrameReordering = false`, so every frame can be decoded the moment it
arrives), and a keyframe whenever the phone asks for one, not on a fixed timer
([[305-backpressure-and-keyframes]]).

**Why H.264 over HEVC:** HEVC gives roughly the same picture at half the bits.
On a home LAN, bits are the one thing we have plenty of, since ~30 Mbps is a
small share of what Wi-Fi 6 can carry. H.264 is decoded by every WebCodecs-capable
Safari and has fewer surprises, so it goes first. HEVC becomes worth it only when
bandwidth is scarce ([[inbox/any-network-access]]).

**Up:** [[000-graph]]

**Links:** [[200-tech-stack]] · [[203-why-screencapturekit]] · [[205-why-webcodecs-not-webrtc-or-mse]] · [[305-backpressure-and-keyframes]] · [[117-nonfunctional-requirements]]
