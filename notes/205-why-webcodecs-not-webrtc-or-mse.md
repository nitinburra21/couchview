---
id: 205
title: Why WebCodecs, not WebRTC or MSE
summary: WebRTC needs a huge stack on the Mac; MSE buffers too much for touch control; WebCodecs takes our already-encoded frames straight to the hardware decoder.
tags: [stack, decision, video]
gate: 2
status: approved
created: 2026-09-25
---

# Why WebCodecs, not WebRTC or MSE

A browser offers three ways to play a live stream. The decision is the most important one in this project.

| Option | Good | Fatal for us |
|---|---|---|
| **WebRTC** | built for live video; handles audio sync | the Mac would need Google's libwebrtc (a huge C++ build) or a hand-written ICE/DTLS/SRTP stack |
| **MSE** (`ManagedMediaSource` on iPhone) | `<video>` handles sync, full screen | frames must be packed into fMP4 segments, and the player buffers ahead. That adds hundreds of ms, which makes tap-to-click feel broken |
| **WebCodecs** | the frames we already encoded go straight to the hardware decoder, and we control latency | we must do [[303-av-sync\|A/V sync]] and [[305-backpressure-and-keyframes\|frame dropping]] ourselves |

The WebCodecs cost is exactly the part worth learning: this is how a video
player works inside. `VideoDecoder` has shipped in iOS Safari since 16.4. It
only works on HTTPS pages ([[207-secure-context-forces-https-on-the-lan]]).

**Up:** [[000-graph]]

**Links:** [[200-tech-stack]] · [[204-why-videotoolbox-h264]] · [[206-why-websocket-for-the-stream]] · [[207-secure-context-forces-https-on-the-lan]] · [[303-av-sync]] · [[305-backpressure-and-keyframes]]
