---
id: inbox-any-network-access
title: Idea — use couchview from any network
summary: Reaching the Mac from outside the home Wi-Fi needs NAT traversal and real authentication; parked for after v1.
tags: [inbox, scope]
status: parked
created: 2026-09-25
---

# Idea — use couchview from any network

Parked by Nitin: "same network for now, then any network and encryption later".
Leaving the LAN changes three things. The phone can no longer reach the Mac
directly, which means NAT traversal, a relay, or a mesh VPN such as Tailscale. A
token in a QR code stops being enough authentication. And bandwidth becomes
scarce, which is when HEVC and an audio codec start to pay for themselves
([[204-why-videotoolbox-h264]] · [[210-why-raw-pcm-audio-in-v1]]).

Encryption is **not** part of this later phase, because v1 already has TLS
([[207-secure-context-forces-https-on-the-lan]]).

**Up:** [[000-graph]]

**Links:** [[001-charter]] · [[103-non-goals-v1]] · [[206-why-websocket-for-the-stream]] · [[304-pairing-and-auth]]
