---
id: 202
title: Why the iPhone side is a web page, not a native app
summary: Nitin's call — no Xcode, no signing, no 7-day reinstall; Safari's WebCodecs gives hardware decoding, which is the only thing a native app was needed for.
tags: [stack, decision]
gate: 2
status: approved
created: 2026-09-25
---

# Why the iPhone side is a web page, not a native app

Nitin chose this on 2026-09-25. The Mac serves one page and the iPhone opens it
in Safari, the same as in couchpad.

A native app would have been the quality ceiling, because it gets
`AVSampleBufferDisplayLayer` and direct UDP. But this Mac has no Xcode (about
15 GB) and no signing identity. A free Apple ID means reinstalling the app
every 7 days, and a paid one costs $99 a year.

The web page loses less than it used to. [[205-why-webcodecs-not-webrtc-or-mse|WebCodecs]]
gives JavaScript the iPhone's **hardware** video decoder, and hardware decoding
is what movie quality depends on. What is still lost: sound needs one tap
before it can play (Safari's autoplay rule), the stream stops when the phone
locks, and the page needs HTTPS ([[207-secure-context-forces-https-on-the-lan]]).
To get full screen, add the page to the Home Screen.

**Up:** [[000-graph]]

**Links:** [[200-tech-stack]] · [[205-why-webcodecs-not-webrtc-or-mse]] · [[207-secure-context-forces-https-on-the-lan]] · [[214-reuse-couchpads-gesture-recogniser]]
