---
id: 302
title: Pipeline — screen to glass, touch to click
summary: SCK frame → VT encode (AVCC) → Wire.pack → Mailbox → wss → wire.js → VideoDecoder → playout clock → canvas; touch → recogniser → JSON → Command.parse → Injector → CGEventPost.
tags: [architecture]
gate: 3
status: approved
created: 2026-09-25
---

# Pipeline — screen to glass, touch to click

**Down (picture):**
1. ScreenCaptureKit hands over an NV12 `CVPixelBuffer` + host-clock pts
   (only `.complete` frames; `.idle` means nothing changed).
2. `Encoder` passes it to VideoToolbox, which calls back with H.264 in AVCC.
   If the `avcC` changed, a **config** message goes first.
3. `Wire.pack` → the viewer's `Mailbox` → the sender task awaits `ws.write`
   ([[305-backpressure-and-keyframes]]).
4. On the phone, `wire.js` splits the message by type → `VideoDecoder.decode`
   → the decoded `VideoFrame` waits in a small queue → each animation frame
   draws the newest frame whose playout time has come, then closes the rest ([[303-av-sync]]).

**Down (sound):** SCK audio buffers (float, planar) → i16 interleaved →
`Wire.pack` → phone → an `AudioBuffer` scheduled at its playout time.

**Up (touch):** pointer events → `touch.js` or `gestures.js` → coalesced to one
move per animation frame → JSON → `Command.parse` → `Injector` → `CGEventPost`.
Tap position = fraction of the picture ([[111-touch-modes]]) → `Geometry` →
display points.

**Up:** [[000-graph]]

**Links:** [[303-av-sync]] · [[305-backpressure-and-keyframes]] · [[111-touch-modes]] · [[112-wire-protocol]] · [[203-why-screencapturekit]] · [[204-why-videotoolbox-h264]]
