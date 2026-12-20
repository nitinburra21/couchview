---
id: HCW-03
title: AVCC and the avcC record — bytes that need no conversion
summary: VideoToolbox emits length-prefixed NAL units plus an avcC record holding SPS/PPS; WebCodecs accepts exactly that, so frames cross the wire untouched.
tags: [hcw, video, format]
gate: 7
status: approved
created: 2026-09-25
---

# AVCC and the avcC record

**What it is.** H.264 output is a series of **NAL units** (network abstraction
layer): slices of picture, plus two setup units, the **SPS** (sequence
parameters: size, profile) and the **PPS** (picture parameters). There are two
ways to write them down:
- **Annex B**: each NAL begins with a start code `00 00 00 01`. Used by
  streams and files like `.h264`.
- **AVCC**: each NAL begins with its length (4 bytes). SPS/PPS live separately,
  in an **avcC record** (`01 64 00 2a ff e1 …`).

VideoToolbox writes AVCC, and puts the avcC record in the format description's
`SampleDescriptionExtensionAtoms["avcC"]`. WebCodecs'
`VideoDecoder.configure({codec, description})` takes that same record as
`description`, and then accepts AVCC chunks. So `Encoder.unpack` copies bytes
out, and the phone feeds them straight in. There's no conversion step, so none
can go wrong.

**The codec string** `avc1.64002a` is just avcC bytes 1–3 in hex: profile
0x64 = High, constraints 0x00, level 0x2a = 4.2 (`AVC.codecString`).

**What breaks without it.** Pass Annex B data after an avcC config (or the reverse)
and the decoder errors or shows nothing. Change resolution without sending a new
config and it decodes garbage. That's why `Hub` sends a **config message
whenever the avcC bytes change**, always before the frame that needs it.

**General principle.** Find the format both ends already speak natively. Every
conversion you don't write is a bug you can't have.

**Up:** [[000-graph]]

**Links:** [[HCW-02-video-compression-and-keyframes]] · [[HCW-04-a-binary-protocol-by-hand]] · [[205-why-webcodecs-not-webrtc-or-mse]] · [[112-wire-protocol]]
