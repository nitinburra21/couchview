---
id: HCW-06
title: The playout clock
summary: The phone can't read the Mac's clock, so it learns the offset from the fastest arrivals, adds an adaptive jitter delay, and plays sound and picture at pts + offset + delay — lip sync for free.
tags: [hcw, video, audio, timing]
gate: 7
status: approved
created: 2026-09-25
---

# The playout clock

**The problem.** A frame says "I was on screen at Mac time 5,000,123 µs". The
phone's clock is different, and packets take a variable 5–50 ms to arrive. So
when should each thing be shown or heard?

**The answer** (`clock.js`, [[303-av-sync]]):
- `arrival − pts` = clock difference + trip time. The **smallest** value over
  the last 2 s is the clock difference plus the *best-case* trip. That's the
  **offset**. Use the minimum, not the mean, because one slow packet must not
  drag everything later.
- **delay** is a safety margin for jitter. It grows 10 ms each time something
  misses its moment, and after 5 calm seconds it shrinks 5 ms per second. It
  stays between 30 and 250 ms.
- Play at **pts + offset + delay**. Audio and video from the same instant have
  the same pts, so they play together. Lip sync needs no extra code.

**Where it plugs in.** Video: every animation frame, draw the newest decoded
frame that's due, and close the older ones. Audio: convert the moment to
AudioContext time with `getOutputTimestamp()` and `start(when)`
([[HCW-08-scheduling-sound-on-the-web]]).

**What breaks without it.** Drawing frames the moment they decode makes motion
jerky, because they arrive unevenly. Playing sound on arrival means clicks,
gaps, and lips that drift.

**General principle.** A *jitter buffer* trades a small, fixed latency for
smoothness. Make the trade adaptive, and measure it (the stats overlay shows
`delay`).

**Up:** [[000-graph]]

**Links:** [[303-av-sync]] · [[HCW-07-decoding-and-drawing-frames]] · [[HCW-08-scheduling-sound-on-the-web]] · [[HCW-01-capturing-the-screen]] · [[117-nonfunctional-requirements]]
