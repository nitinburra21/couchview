---
id: HCW-07
title: Decoding and drawing frames
summary: WebCodecs' VideoDecoder turns chunks into GPU VideoFrames; a requestAnimationFrame loop draws the newest due frame onto a canvas and closes every frame it doesn't draw.
tags: [hcw, web, video]
gate: 7
status: approved
created: 2026-09-25
---

# Decoding and drawing frames

**What it is** (`player.js`, [[205-why-webcodecs-not-webrtc-or-mse]]):
1. On a config message: `new VideoDecoder({output, error})`, then
   `configure({codec, description: avcC, optimizeForLatency: true})`.
2. Each video message: `decode(new EncodedVideoChunk({type: key ? "key" : "delta",
   timestamp: pts, data}))`. The browser uses the phone's hardware decoder.
3. `output(frame)` pushes a `VideoFrame` onto a short queue.
4. Every `requestAnimationFrame`: find the newest frame whose playout time has
   come ([[HCW-06-the-playout-clock]]), `drawImage` it onto the canvas, and
   `close()` it and every older one.

**The three things that break if forgotten:**
- **`close()` every VideoFrame.** Frames hold GPU memory. Keep a few dozen and
  the decoder stalls. The queue is also capped at 8.
- **Decoder errors** need a restart: a new decoder, reconfigured, then waiting
  for a keyframe ([[HCW-05-backpressure-drop-to-a-keyframe]]).
- **Falling behind** (`decodeQueueSize > 4`, or a frame more than 500 ms late)
  means drop to a keyframe and ask for one.

**The canvas never changes size for zoom.** It's the picture's size, and CSS
`translate + scale` moves it ([[HCW-12-touch-as-pure-functions]]). The GPU
composites that, so a pinch costs no redraw.

**General principle.** On the web, "the browser does it" still leaves you owning
lifetimes. Anything backed by a GPU or OS resource has an explicit `close()`.

**Up:** [[000-graph]]

**Links:** [[205-why-webcodecs-not-webrtc-or-mse]] · [[HCW-06-the-playout-clock]] · [[HCW-05-backpressure-drop-to-a-keyframe]] · [[207-secure-context-forces-https-on-the-lan]] · [[HCW-12-touch-as-pure-functions]]
