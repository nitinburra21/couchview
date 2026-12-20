---
id: 305
title: Backpressure and keyframes
summary: When the socket can't keep up, drop queued video and resume at a fresh keyframe; the phone does the same when its decoder falls behind; a new viewer gets a keyframe of the last frame.
tags: [architecture, video, network]
gate: 3
status: approved
created: 2026-09-25
---

# Backpressure and keyframes

H.264 delta frames only make sense on top of the frames before them. Drop one,
and everything after it is garbage until the next **keyframe**. So frames are
never dropped one by one. We **drop to a keyframe**:

**On the Mac (`Mailbox`)**: `ws.write` waits while TCP's buffer is full. Frames
arriving meanwhile queue in the mailbox. If queued video goes over **6 frames
or 3 MB** (≈100 ms), every queued video frame is discarded, `needKey` is set,
and the encoder is asked for a keyframe. Until one arrives, delta frames are
dropped on sight. Audio is small and always queued, but trimmed to its newest
500 ms. Config messages are never dropped.

**On the phone**: if `decodeQueueSize > 4` or a frame is already more than
500 ms late, the phone discards until the next keyframe and sends `key-frame`.
The Mac grants at most one forced keyframe per 250 ms.

**New viewer on a still screen**: ScreenCaptureKit sends nothing while nothing
changes, so the phone would stay black. The encoder keeps the last pixel buffer
and re-encodes it as a keyframe on demand ([[403-a-still-screen-needs-a-refresh-frame]]).
A safety keyframe also goes out every 10 s.

**Up:** [[000-graph]]

**Links:** [[206-why-websocket-for-the-stream]] · [[204-why-videotoolbox-h264]] · [[302-pipeline]] · [[117-nonfunctional-requirements]] · [[403-a-still-screen-needs-a-refresh-frame]]
