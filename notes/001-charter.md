---
id: 001
title: Charter — what couchview is
summary: The Mac's whole screen and sound streamed to an iPhone web page at movie quality, with touches driving the mouse.
tags: [meta]
gate: 1
status: approved
created: 2026-09-25
---

# Charter — what couchview is

`couchview` puts your Mac's whole screen, with its sound, on your iPhone, in
good enough quality to watch a movie from the couch. When you touch the picture,
the Mac responds. You tap where you want to click, or you switch to a
[[111-touch-modes|trackpad mode]] like couchpad's.

It is the idea that couchpad parked in its inbox note "screen-mirroring".
Couchpad only *drives* the Mac. Couchview also *shows* it. The input half is
already solved in couchpad, so the gesture code is reused rather than reinvented
([[214-reuse-couchpads-gesture-recogniser]]).

v1 works only on the same Wi-Fi network. Reaching the Mac from any network, with
stronger security, is a later phase parked in [[inbox/any-network-access]].

Why this project: it teaches what couchpad could not. That means real-time
video (capture, hardware encoding, keyframes, bitrate), audio and video sync,
backpressure on a network that can't keep up, and TLS with a certificate
authority you run yourself ([[207-secure-context-forces-https-on-the-lan]]).

**Up:** [[000-graph]]

**Links:** [[002-open-questions]] · [[200-tech-stack]] · [[100-problem-watch-and-drive-from-the-couch]] · [[103-non-goals-v1]] · [[111-touch-modes]]
