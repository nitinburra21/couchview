---
id: 411
title: Reaching couchview over Tailscale
summary: Away from home, couchview binds loopback only and Tailscale serve fronts it with a real ts.net certificate, so no port is opened and the phone needs no custom CA.
tags: [build-log, network, tls]
gate: 4
status: approved
created: 2026-12-20
---

# Reaching couchview over Tailscale

Away from home, `scripts/remote.sh` runs couchview on `127.0.0.1` (`--dev-http`) and puts `tailscale serve` in front of it, which gives HTTPS on `https://<mac>.<tailnet>.ts.net`.

Why not just reuse the LAN setup? The local CA is name-constrained to `.local` and private ranges ([[307-certificate-lifecycle]]). Tailscale addresses (100.64/10) and `ts.net` names fall outside that, so the phone would reject the certificate. Widening the constraint would weaken the safety catch. Tailscale's own certificate comes from Let's Encrypt, so WebCodecs still gets its secure context ([[207-secure-context-forces-https-on-the-lan]]) and nothing has to be installed on the phone.

Why it is safe: loopback means the only way in is the tailnet, which only Nitin's devices can join. The token check from [[304-pairing-and-auth]] still runs underneath. No router port is opened.

Why it stays smooth: the page already derives `wss://` and the host from `location`, so the same player works unchanged. Internet jitter is absorbed by the adaptive playout delay ([[303-av-sync]]), and congestion falls back to drop-to-keyframe ([[305-backpressure-and-keyframes]]). Nitin's home upload measured 700 Mbps, so the script defaults to the 35 Mbps Max preset. Higher buys little visible sharpness but makes keyframes bigger, and each one is a latency spike. Away from home the limit is the phone's own network, so on weak cellular pass `--bitrate 12`. A relayed (DERP) path adds latency: `tailscale status` should say `direct`.

The script also runs `caffeinate -d`, because a sleeping display gives ScreenCaptureKit nothing to capture ([[203-why-screencapturekit]]).

**Up:** [[000-graph]]

**Links:** [[307-certificate-lifecycle]] · [[207-secure-context-forces-https-on-the-lan]] · [[304-pairing-and-auth]] · [[303-av-sync]] · [[305-backpressure-and-keyframes]] · [[203-why-screencapturekit]]
