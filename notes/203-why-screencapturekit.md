---
id: 203
title: Why ScreenCaptureKit
summary: The only current macOS capture API — GPU frames, only-when-changed delivery, cursor control, and system audio in the same stream.
tags: [stack, decision, macos]
gate: 2
status: approved
created: 2026-09-25
---

# Why ScreenCaptureKit

ScreenCaptureKit (SCK) is the only screen capture API that current macOS still
supports. Its predecessors `CGDisplayStream` and `AVCaptureScreenInput` are
deprecated.

It does four things couchview needs:
- **GPU-backed frames** (`IOSurface`). These go into the
  [[204-why-videotoolbox-h264|hardware encoder]] without being copied through the CPU.
- **Frames only when the screen changes.** An idle desktop costs almost no
  bandwidth, while a movie runs at the full rate.
- **System audio in the same stream**, timestamped on the same clock as the
  video. This is what makes [[303-av-sync|audio/video sync]] possible
  ([[210-why-raw-pcm-audio-in-v1]]).
- **Cursor on or off, and choosing what to capture**: one display, or everything
  except couchview's own window.

The price is the Screen Recording permission ([[211-two-macos-permissions]]).

**Up:** [[000-graph]]

**Links:** [[200-tech-stack]] · [[204-why-videotoolbox-h264]] · [[210-why-raw-pcm-audio-in-v1]] · [[211-two-macos-permissions]] · [[303-av-sync]]
