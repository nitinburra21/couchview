---
id: 407
title: The encoder callback can re-enter the encoder
summary: VideoToolbox may call the output handler inside EncodeFrame, and that path can end in requestKeyFrame() on the same thread — a plain lock would deadlock, so Encoder uses NSRecursiveLock.
tags: [build-log, concurrency, video]
gate: 4
status: approved
created: 2026-09-25
---

# The encoder callback can re-enter the encoder

The chain: `Encoder.encode` takes its lock and calls
`VTCompressionSessionEncodeFrame`. VideoToolbox is allowed to call the output
handler *before returning*, on the same thread. The handler calls `Hub.encoded`,
which pushes into the viewer's `Mailbox`. If that push overflows, it returns
"need a keyframe" ([[305-backpressure-and-keyframes]]), and the hub calls
`Encoder.requestKeyFrame()`, which wants the lock the thread already holds.

With `NSLock` that is a self-deadlock, and it would only happen when the network
is struggling, which is the worst time to freeze. `NSRecursiveLock` lets the
same thread back in. `requestKeyFrame` is safe re-entered: it only sets a flag,
and its "re-encode the still picture" branch can't fire, because a frame was
submitted a moment ago.

General principle: before holding a lock across a call into someone else's
code, ask whether that code can call you back.

**Up:** [[000-graph]]

**Links:** [[306-concurrency-model]] · [[305-backpressure-and-keyframes]] · [[204-why-videotoolbox-h264]] · [[403-a-still-screen-needs-a-refresh-frame]]
