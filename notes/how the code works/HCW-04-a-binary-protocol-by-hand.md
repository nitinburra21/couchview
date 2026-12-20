---
id: HCW-04
title: A binary protocol by hand
summary: Media goes as binary WebSocket messages with a 1-byte type and fixed little-endian headers; control goes as JSON text; golden bytes shared by both test suites keep the two ends honest.
tags: [hcw, protocol]
gate: 7
status: approved
created: 2026-09-25
---

# A binary protocol by hand

**What it is.** One WebSocket carries two kinds of message
([[112-wire-protocol]]):
- **binary, Mac → phone**: byte 0 is the type (1 config, 2 video, 3 audio),
  then a fixed header (flags, `i64` pts in µs, sample rate…), then the payload.
  All little-endian. `Wire.pack` writes it; `wire.js` reads it with a `DataView`.
- **text JSON, both ways**: hello, welcome, bye, and every touch and key.

**Why split it like that.** Media is ~99% of the bytes and arrives 150 times a
second, so a 10-byte header beats JSON plus base64 (which is 33% bigger and
costs a parse). Control messages are rare and should be readable in a log,
which JSON gives for free.

**Rebuild notes.** Why `i64` microseconds for time? Integer, exact, and a
Number holds it exactly for 285 years. Why little-endian? Both CPUs are, so it
costs nothing. Why WebSocket framing instead of our own length prefixes? The
WebSocket already delivers whole messages.

**What keeps the two ends in step:** `Tests/fixtures/wire-golden.json` holds the
exact hex for one message of each type. The Swift test asserts `Wire.pack`
produces it. The JS test asserts `wire.js` reads it back. Change one side
without the other and a test goes red.

**General principle.** Put the protocol on paper as bytes, then test *both*
implementations against the same bytes. A shared fixture is a contract that
two languages can both sign.

**Up:** [[000-graph]]

**Links:** [[112-wire-protocol]] · [[HCW-03-avcc-and-the-avcc-record]] · [[HCW-05-backpressure-drop-to-a-keyframe]] · [[502-deep-json-crashed-the-app-before-auth]] · [[500-test-strategy]]
