---
id: 206
title: Why a WebSocket carries the stream
summary: Safari can only open TCP-based sockets to a plain server; on a LAN TCP is fine as long as the Mac drops frames instead of queueing them.
tags: [stack, decision, network]
gate: 2
status: approved
created: 2026-09-25
---

# Why a WebSocket carries the stream

Once [[205-why-webcodecs-not-webrtc-or-mse|WebCodecs]] is decided, the only
remaining question is how the bytes travel, and a web page has few choices. A
WebSocket is the one socket Safari can open to a small server we write
ourselves. There is one socket, with binary messages for video and audio going
to the phone and JSON messages for touches coming back ([[112-wire-protocol]]).

WebSocket runs over TCP. If a packet is lost, TCP holds back everything behind
it until the retransmission arrives (head-of-line blocking). On a home LAN, loss
is rare and a retransmission takes a few milliseconds, so this is an acceptable
cost. It stops being acceptable if the Mac keeps queueing frames the network
can't carry, because latency then grows without limit. The rule is: **when the
socket backs up, drop frames on the Mac and resume at the next keyframe**
([[305-backpressure-and-keyframes]]).

The page itself must be HTTPS, so the socket must be `wss://`
([[207-secure-context-forces-https-on-the-lan]]). If Wi-Fi loss proves to be a
real problem, WebTransport (built on UDP) is the upgrade path. That belongs in a
later version, not v1.

**Up:** [[000-graph]]

**Links:** [[205-why-webcodecs-not-webrtc-or-mse]] · [[112-wire-protocol]] · [[305-backpressure-and-keyframes]] · [[207-secure-context-forces-https-on-the-lan]] · [[208-why-hummingbird-server]]
