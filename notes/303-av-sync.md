---
id: 303
title: A/V sync — one playout clock
summary: Every item carries the Mac's host-clock pts; the phone learns the offset from the fastest arrivals, adds an adaptive delay, and schedules both sound and picture on that one clock.
tags: [architecture, video, audio]
gate: 3
status: approved
created: 2026-09-25
---

# A/V sync — one playout clock

ScreenCaptureKit stamps audio and video on **the same Mac clock**, so "these
belong together" arrives for free. The phone's job is to play both at
`pts + offset + delay` on its own clock:

- **offset**: over the last ~2 s, the smallest `arrival − pts`. The fastest
  packet reveals clock difference plus minimum network time. Using the minimum,
  not the average, means slow packets don't drag the offset.
- **delay**: a jitter margin, starting at 60 ms. If something arrives *after*
  its playout time, delay grows by 10 ms (max 250). After 5 s of nothing late,
  it shrinks by 5 ms (min 30). This is where latency is traded against smoothness.

Audio: `performance.now()` target → AudioContext time through
`getOutputTimestamp()` → `AudioBufferSourceNode.start(when)`. Chunks that are
already late are dropped. Chunks within 20 ms of the previous end are butted
against it, so there are no clicks. Video: on each animation frame, draw the
newest decoded frame that is due. Both follow one clock, so lip sync is
automatic ([[117-nonfunctional-requirements|N8]]). `clock.js` is pure and tested in Node.

(Revised from [[210-why-raw-pcm-audio-in-v1]]'s "audio is the master clock". A
shared clock gives the same result, and it still works when the Mac is silent,
because ScreenCaptureKit sends no audio then.)

**Up:** [[000-graph]]

**Links:** [[210-why-raw-pcm-audio-in-v1]] · [[302-pipeline]] · [[305-backpressure-and-keyframes]] · [[117-nonfunctional-requirements]] · [[203-why-screencapturekit]]
