---
id: HCW-05
title: Backpressure — drop to a keyframe
summary: When the network can't keep up, a live stream must shed data, not queue it; the Mailbox drops all queued video past 6 frames and restarts at a fresh keyframe, so latency stays bounded.
tags: [hcw, network, video]
gate: 7
status: approved
created: 2026-09-25
---

# Backpressure — drop to a keyframe

**The problem.** The encoder makes 60 frames a second, whatever the Wi-Fi is
doing. If the microwave comes on and the link halves, TCP slows down, and
`ws.write` starts to *wait* (that waiting is backpressure). Frames that keep
arriving must go *somewhere*. Queue them, and the phone falls further behind
every second: the picture is live but a minute old. Film streaming services
buffer on purpose. A remote control can't.

**The rule** ([[305-backpressure-and-keyframes]]). Each viewer has a `Mailbox`.
The encoder pushes, and one sender task pops and awaits the write. On push:
- More than **6 video frames or 3 MB** queued (about 100 ms)? Discard all
  queued video, set `needKey`, and ask the encoder for a keyframe.
- While `needKey`, delta frames are dropped as they arrive (they'd be garbage,
  see [[HCW-02-video-compression-and-keyframes]]). The first keyframe clears it.
- Audio is small, so it's kept, trimmed to its newest 500 ms. Text and config
  are never dropped.

The phone does the same when *its* decoder falls behind, and sends `key-frame`.

**Proven by** the protocol test that stops reading for 4 s. The Mac's memory
grows by less than 60 MB, the stream resumes, and every gap in the timestamps
restarts on a keyframe.

**General principle.** For live data, freshness beats completeness. Bound every
queue, and when you shed load, shed it in units the receiver can recover from.

**Up:** [[000-graph]]

**Links:** [[305-backpressure-and-keyframes]] · [[206-why-websocket-for-the-stream]] · [[HCW-02-video-compression-and-keyframes]] · [[HCW-13-concurrency-without-surprises]] · [[117-nonfunctional-requirements]]
