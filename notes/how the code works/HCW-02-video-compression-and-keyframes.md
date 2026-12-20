---
id: HCW-02
title: Video compression and keyframes
summary: H.264 sends a full picture (keyframe) now and then and only differences in between; that one fact explains the settings, the drop policy and the refresh frame.
tags: [hcw, video]
gate: 7
status: approved
created: 2026-09-25
---

# Video compression and keyframes

**What it is.** A 2560×1440 frame is about 5.5 MB raw. At 60 fps that's 2.6 GB/s.
H.264 gets it to ~20 Mbps (about 40 KB per frame) by sending a **keyframe**
(I-frame: a complete picture, maybe 300 KB) and then **delta frames**
(P-frames: "move these blocks, fix these bits", often a few KB).
VideoToolbox runs this on the M4's media engine, so the CPU barely notices.

**The settings, and why each exists** ([[204-why-videotoolbox-h264]]):
- `RealTime`: favour speed over squeezing out bits.
- `AllowFrameReordering = false` means **no B-frames**. B-frames refer to *future*
  frames, so the decoder must wait for later frames before showing earlier ones.
  That's fine for films on disk, but it adds latency when a finger is waiting.
- `ForceKeyFrame` on demand, not on a timer. Keyframes are expensive, so they're
  only made when someone needs a fresh start: a new viewer, or a
  [[HCW-05-backpressure-drop-to-a-keyframe|dropped frame]].
- `AverageBitRate` + `DataRateLimits`: a quality budget plus a hard ceiling.

**What breaks without the keyframe idea.** Drop one delta frame, and every frame
after it decodes to smeared garbage until the next keyframe. That's why frames
are never dropped one at a time. It's also why a phone joining a still screen
needs a [[403-a-still-screen-needs-a-refresh-frame|re-encoded last picture]].

**General principle.** Compression buys bandwidth by creating *dependencies*
between pieces of data. Every loss-handling rule downstream exists to respect
those dependencies.

**Up:** [[000-graph]]

**Links:** [[204-why-videotoolbox-h264]] · [[HCW-03-avcc-and-the-avcc-record]] · [[HCW-05-backpressure-drop-to-a-keyframe]] · [[403-a-still-screen-needs-a-refresh-frame]] · [[407-the-encoder-callback-can-reenter]]
