---
id: HCW-00
title: The whole system in one picture
summary: Reading order for the teach-back notes, and the one diagram to redraw from memory before rebuilding couchview.
tags: [hcw]
gate: 7
status: approved
created: 2026-09-25
---

# The whole system in one picture

If you can redraw this from memory and explain each arrow, you can rebuild couchview:

```
 MAC                                                          IPHONE (Safari)
 ScreenCaptureKit ──NV12 frame + host-clock pts──▶ VideoToolbox
       │ (only when pixels change)                     │ H.264, AVCC, no B-frames
       │                                               ▼
       └─ system audio (float) ──▶ Int16 PCM ──▶ Wire.pack ──▶ Mailbox ──▶ wss:// ──▶ wire.js
                                                  (1-byte type)   (drop to      (TLS,   │
                                                                   keyframe)    token)  ▼
 CGEventPost ◀── Injector ◀── Command.parse ◀── JSON ◀─────────────── touch.js / gestures.js
                               (depth, clamp)                          ▲         VideoDecoder → frames
                                                                       │         AudioBuffer  → speaker
                                                                  view.js (zoom)   └── one playout clock
```

**Read in this order.** Each note answers what it is, why it's here, what breaks
without it, and the general principle.

1. Getting pixels and sound: [[HCW-01-capturing-the-screen]] → [[HCW-02-video-compression-and-keyframes]] → [[HCW-03-avcc-and-the-avcc-record]]
2. Moving them: [[HCW-04-a-binary-protocol-by-hand]] → [[HCW-05-backpressure-drop-to-a-keyframe]]
3. Playing them: [[HCW-06-the-playout-clock]] → [[HCW-07-decoding-and-drawing-frames]] → [[HCW-08-scheduling-sound-on-the-web]]
4. Trust: [[HCW-09-secure-contexts-and-your-own-ca]] → [[HCW-10-pairing-and-authentication]]
5. Control: [[HCW-11-injecting-input-with-cgevent]] → [[HCW-12-touch-as-pure-functions]]
6. Plumbing: [[HCW-13-concurrency-without-surprises]] → [[HCW-14-macos-permissions-and-code-signing]]
7. Confidence: [[HCW-15-testing-what-needs-permissions]]
8. Then say it out loud: [[HCW-99-what-i-can-now-explain-in-an-interview]]

**Up:** [[000-graph]]

**Links:** [[302-pipeline]] · [[300-module-layout]] · [[200-tech-stack]] · [[HCW-99-what-i-can-now-explain-in-an-interview]]
