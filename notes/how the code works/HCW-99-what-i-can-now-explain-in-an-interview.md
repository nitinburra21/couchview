---
id: HCW-99
title: What I can now explain in an interview
summary: Twelve questions an interviewer could ask about couchview, each with the answer in two or three sentences and the note that backs it.
tags: [hcw, interview]
gate: 7
status: approved
created: 2026-09-25
---

# What I can now explain in an interview

**"Walk me through it."** The Mac captures the screen with ScreenCaptureKit,
compresses it to H.264 on the hardware encoder, and sends it over a TLS WebSocket.
The iPhone's browser decodes it in hardware with WebCodecs and plays it on a
jitter-buffered clock. Touches go back as JSON and become real CGEvents
([[HCW-00-the-whole-system-in-one-picture]]).

**"Why not WebRTC?"** The Mac side would need Google's libwebrtc or a
hand-written ICE/DTLS/SRTP stack. WebCodecs takes the frames I already have
([[205-why-webcodecs-not-webrtc-or-mse]]).

**"Why TCP for video? Isn't that wrong?"** On a LAN, loss is rare and a
retransmit costs milliseconds. What kills latency is *queueing*, so I bound the
queue and drop to a keyframe ([[HCW-05-backpressure-drop-to-a-keyframe]]).

**"What's a keyframe, and why no B-frames?"** A keyframe is a complete picture;
deltas depend on what came before. B-frames depend on the *future*, which costs
latency ([[HCW-02-video-compression-and-keyframes]]).

**"How do you keep lip sync?"** Both streams carry the Mac's host-clock time. The
phone learns the clock offset from the *fastest* arrivals and plays everything
at pts + offset + an adaptive delay ([[HCW-06-the-playout-clock]]).

**"Why HTTPS on a home network?"** WebCodecs only exists in secure contexts. I run
a name-constrained CA, so even a leaked key can't impersonate a real site
([[HCW-09-secure-contexts-and-your-own-ca]]).

**"How is it secured?"** TLS one way, a 128-bit token the other, compared in
constant time, one viewer, and nothing sent before auth. The pre-auth parser was
still attack surface: testing found a deep-JSON crash
([[502-deep-json-crashed-the-app-before-auth]]).

**"Hardest bug?"** Either that one, or a self-deadlock waiting to happen, where
VideoToolbox calls back into the encoder while holding its lock
([[407-the-encoder-callback-can-reenter]]).

**"Actor or lock?"** An actor where calls must not overlap, a lock where items
must stay in order. Tasks don't preserve creation order
([[HCW-13-concurrency-without-surprises]]).

**"How do you test things that need permissions?"** Replace only the edges, run
the real code between them, and drive a real headless browser over the DevTools
protocol ([[HCW-15-testing-what-needs-permissions]]).

**"Why do macOS grants vanish on rebuild?"** They're keyed to the code
signature, and an ad-hoc signature is the binary's hash
([[HCW-14-macos-permissions-and-code-signing]]).

**"What would you do next?"** Off-LAN access (NAT traversal, stronger auth, HEVC
and Opus, since bandwidth becomes scarce), then typing
([[inbox/any-network-access]] · [[inbox/typing]]).

**Up:** [[000-graph]]

**Links:** [[HCW-00-the-whole-system-in-one-picture]] · [[HCW-05-backpressure-drop-to-a-keyframe]] · [[HCW-06-the-playout-clock]] · [[HCW-09-secure-contexts-and-your-own-ca]] · [[HCW-13-concurrency-without-surprises]] · [[502-deep-json-crashed-the-app-before-auth]]
