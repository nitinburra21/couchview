---
id: 403
title: A still screen needs a refresh frame
summary: ScreenCaptureKit sends nothing while nothing changes, so a phone joining a paused film would see black; the encoder keeps the last picture and re-encodes it as a keyframe on request.
tags: [build-log, video]
gate: 4
status: approved
created: 2026-09-25
---

# A still screen needs a refresh frame

[[203-why-screencapturekit|ScreenCaptureKit]] only delivers `.complete` frames
when pixels change. That's great for bandwidth, and wrong for a phone that has
just joined. H.264 needs a keyframe to start from, and the encoder can only
make one from a frame it's given. With a paused film, no frame is coming.

So `Encoder` keeps a reference to the last `CVPixelBuffer`. `requestKeyFrame()`
(on join, or when the phone lost its place per
[[305-backpressure-and-keyframes]]) sets "force keyframe". If nothing has been
submitted for 100 ms, it re-submits that last picture straight away, stamped
with *now* on the host clock, so the phone's [[303-av-sync|playout clock]]
treats it as current.

Two details: timestamps passed to VideoToolbox must strictly increase (a
refresh could tie with a real frame, so it's nudged 1 µs). And requests are
rate-limited to one per 250 ms, so a struggling phone can't turn the stream
into all keyframes.

**Up:** [[000-graph]]

**Links:** [[305-backpressure-and-keyframes]] · [[204-why-videotoolbox-h264]] · [[203-why-screencapturekit]] · [[303-av-sync]]
