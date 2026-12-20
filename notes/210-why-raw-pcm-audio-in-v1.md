---
id: 210
title: Why raw PCM audio in v1
summary: 48 kHz stereo PCM is 1.5 Mbps — noise next to the video on a LAN — and skipping the audio codec means no encoder, no Safari 26 floor, and one less thing to debug.
tags: [stack, decision, audio]
gate: 2
status: approved
created: 2026-09-25
---

# Why raw PCM audio in v1

[[203-why-screencapturekit|ScreenCaptureKit]] delivers system audio as PCM
samples. v1 sends them **as they are**, as 16-bit stereo at 48 kHz, which comes
to 1.5 Mbps. That is about 5% of the video bitrate and costs nothing on a LAN.

On the phone, each chunk becomes an `AudioBuffer`, scheduled with
`AudioBufferSourceNode.start(when)` at its playout time. That is simpler
than the `AudioWorklet` ring buffer planned at Gate 2, and it has the
same accuracy, because Web Audio's scheduler is sample-exact ([[303-av-sync]]). The alternative is to compress to Opus or AAC and decode with
WebCodecs `AudioDecoder`. That needs Safari 26 (older iOS only had the video
half), plus an encoder on the Mac and a second decode queue to reason about.

Timing: Gate 2 planned for audio to be the master clock. Gate 3 replaced
that with one shared playout clock that both audio and video follow, because a
silent Mac sends no audio at all ([[303-av-sync]]). When [[inbox/any-network-access|bandwidth
becomes scarce]], switch to Opus.

**Up:** [[000-graph]]

**Links:** [[203-why-screencapturekit]] · [[303-av-sync]] · [[205-why-webcodecs-not-webrtc-or-mse]] · [[002-open-questions]] · [[117-nonfunctional-requirements]]
