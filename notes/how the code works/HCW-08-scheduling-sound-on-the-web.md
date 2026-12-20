---
id: HCW-08
title: Scheduling sound on the web
summary: Each PCM chunk becomes an AudioBuffer started at an exact AudioContext time; chunks close together are butted end to end; and iOS adds three rules — a tap to start, the silent switch, and sleep.
tags: [hcw, web, audio]
gate: 7
status: approved
created: 2026-09-25
---

# Scheduling sound on the web

**What it is** (`player.js`, [[210-why-raw-pcm-audio-in-v1]]):
1. The tap on "Connect" creates the `AudioContext` (48 kHz). iOS only lets
   sound start inside a user gesture.
2. For each audio message: Int16 → Float32 into an `AudioBuffer`, then
   `createBufferSource().start(when)`.
3. `when` = the [[HCW-06-the-playout-clock|playout moment]], converted from
   `performance.now()` to AudioContext time with `getOutputTimestamp()`. That
   conversion includes the output latency, so "when" means *heard*, not *queued*.
4. If `when` is within 20 ms of where the last chunk ends, use exactly that end,
   so there's no gap and no click. If it's already past, drop the chunk and note it as late.

Web Audio's scheduler is sample-exact, which is why this simple approach
replaced the AudioWorklet ring buffer planned at Gate 2.

**The iPhone's rules** ([[402-ios-audio-session-and-silent-switch]]):
`navigator.audioSession.type = "playback"`, or the silent switch mutes it; a Wake
Lock, or the phone locks mid-film; resume audio when the page becomes visible again.

**What breaks without scheduling.** Playing each chunk "now" means network
jitter becomes audible stutter, and the sound drifts away from the picture.

**General principle.** For media, never ask "play this now". Ask "play this at
time T" on a clock you control.

**Up:** [[000-graph]]

**Links:** [[210-why-raw-pcm-audio-in-v1]] · [[402-ios-audio-session-and-silent-switch]] · [[HCW-06-the-playout-clock]] · [[303-av-sync]]
