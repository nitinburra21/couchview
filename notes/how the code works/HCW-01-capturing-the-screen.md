---
id: HCW-01
title: Capturing the screen
summary: ScreenCaptureKit hands over GPU frames only when pixels change, plus system audio, all stamped on the Mac's host clock.
tags: [hcw, macos, video]
gate: 7
status: approved
created: 2026-09-25
---

# Capturing the screen

**What it is.** `ScreenCapture` asks ScreenCaptureKit for the main display, in
real pixels (Retina = 2× points), NV12 format, up to 60 fps, with system audio.
It excludes couchview's own windows. SCK calls
`stream(_:didOutputSampleBuffer:of:)` on a serial queue with a `CMSampleBuffer`
for each new picture or chunk of sound.

**The four facts to rebuild it:**
1. Check the **frame status** attachment. Only `.complete` carries a new
   picture; `.idle` means "nothing changed". That's why a still desktop costs
   no bandwidth, and also why a new viewer needs a
   [[403-a-still-screen-needs-a-refresh-frame|refresh frame]].
2. Ask for **NV12** (`420YpCbCr8BiPlanarVideoRange`). It's the H.264 encoder's
   native input, so there's no colour conversion pass.
3. Every buffer's `presentationTimeStamp` is on the **host clock**, for audio
   and video alike. That shared clock is the foundation of
   [[HCW-06-the-playout-clock|lip sync]].
4. Audio arrives as **Float32, usually planar** (one buffer per channel), read
   via `withAudioBufferList`. We interleave it to Int16 ([[210-why-raw-pcm-audio-in-v1]]).

**What breaks without it.** There's no alternative in current macOS
(`CGDisplayStream` is deprecated). Without the Screen Recording permission,
SCK fails to start, which is why the Controller
[[504-capture-errors-were-swallowed|listens for its errors]].

**General principle.** Prefer APIs that push *changes* over APIs you poll. They
save work when nothing happens, and they tell you *when* each thing happened.

**Up:** [[000-graph]]

**Links:** [[203-why-screencapturekit]] · [[HCW-02-video-compression-and-keyframes]] · [[HCW-06-the-playout-clock]] · [[211-two-macos-permissions]] · [[HCW-00-the-whole-system-in-one-picture]]
