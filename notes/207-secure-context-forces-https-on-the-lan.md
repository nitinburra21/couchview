---
id: 207
title: A secure context forces HTTPS even on the LAN
summary: WebCodecs and AudioWorklet only exist on HTTPS pages, so plain http://192.168.x.x would show a blank screen — v1 needs TLS with a certificate the iPhone trusts.
tags: [stack, security, gotcha]
gate: 2
status: approved
created: 2026-09-25
---

# A secure context forces HTTPS even on the LAN

Browsers expose powerful APIs only in a *secure context*, meaning an HTTPS page
or `localhost`. `VideoDecoder` is on that list, and so is `AudioWorklet`. Served
over plain `http://192.168.1.20`, couchview's page would load, but those two
APIs would simply not exist. There would be no error, just a black screen.
Couchpad never met this because touch events aren't restricted.

So TLS is not a later phase. It is a **prerequisite for video in v1**. The
certificate must be one the iPhone trusts, because Safari will not let a
self-signed warning page open a secure context for WebCodecs. The answer is a
small certificate authority that couchview runs itself, which the iPhone
trusts once ([[209-why-a-local-ca-with-swift-certificates]]).

A side effect: v1 traffic is encrypted, so "add encryption" drops out of the
later phase ([[inbox/any-network-access]]).

**Up:** [[000-graph]]

**Links:** [[205-why-webcodecs-not-webrtc-or-mse]] · [[209-why-a-local-ca-with-swift-certificates]] · [[208-why-hummingbird-server]] · [[304-pairing-and-auth]] · [[210-why-raw-pcm-audio-in-v1]]
