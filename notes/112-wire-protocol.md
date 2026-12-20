---
id: 112
title: Wire protocol
summary: One wss:// socket — binary media messages (config, video, audio) Mac→phone with a 1-byte type; JSON text messages both ways for hello, input and control.
tags: [requirements, protocol]
gate: 3
status: approved
created: 2026-09-25
---

# Wire protocol

**Binary, Mac → phone** (little-endian, byte 0 = type):

| Type | Layout after the type byte |
|---|---|
| `1` video config | u16 width · u16 height · u8 n · n bytes codec string (`avc1.64002a`) · rest = `avcC` record |
| `2` video frame | u8 flags (bit0 = keyframe) · i64 pts µs · rest = H.264 in AVCC (length-prefixed NAL units) |
| `3` audio | u8 channels · u8 0 · u16 0 · u32 sample rate · i64 pts µs · rest = interleaved i16 PCM |

The AVCC framing is what VideoToolbox emits and what WebCodecs accepts when
given the `avcC` record as `description`, so frames go **straight through, with
no conversion** ([[205-why-webcodecs-not-webrtc-or-mse]]). `pts` is the Mac's
host clock ([[303-av-sync]]).

**Text JSON, phone → Mac:** `hello{token}` first (else closed, [[304-pairing-and-auth]]);
`key-frame` (the phone lost its place, [[305-backpressure-and-keyframes]]);
direct input `tap{x,y,b,n}` · `press{x,y}` · `drag{x,y}` · `release{x,y}` ·
`scroll-at{x,y,dx,dy}`; trackpad input, couchpad's own names: `move{dx,dy}` ·
`click{b,n}` · `down{b}` · `up{b}` · `scroll{dx,dy}`; keys `key{k}` · `media{k}`.

**Text JSON, Mac → phone:** `welcome{w,h,name}` · `bye{reason}` with reason
`replaced` | `stopped` | `bad-token` | `new-code`.

**Drop, don't crash:** an unknown type, missing field, wrong type or
out-of-range value drops that one message. `x,y` are clamped to 0–1, deltas to
±2000, `n` to 1–3, and key names must be on a fixed list. The Mac never opens
or runs anything that the phone names.

**Up:** [[000-graph]]

**Links:** [[304-pairing-and-auth]] · [[303-av-sync]] · [[305-backpressure-and-keyframes]] · [[111-touch-modes]] · [[301-data-model]] · [[206-why-websocket-for-the-stream]]
