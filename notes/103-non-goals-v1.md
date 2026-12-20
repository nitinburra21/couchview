---
id: 103
title: Non-goals for v1
summary: No off-LAN access, no multiple viewers, no typing, no multi-display choice, no Android/desktop target, no native app, no audio codec.
tags: [requirements, scope]
gate: 3
status: approved
created: 2026-09-25
---

# Non-goals for v1

v1 deliberately will **not**:

- work outside the home Wi-Fi ([[inbox/any-network-access]]);
- let two phones watch at once. The newest phone replaces the old one ([[304-pairing-and-auth]]);
- type text. Couchpad already has a keyboard, and couchview's keys are the
  movie keys ([[116-phone-page-layout]]). Parked in [[inbox/typing]];
- choose between displays. It streams the main display only;
- target Android or desktop browsers. They may work (Chrome has WebCodecs),
  but only iPhone Safari is tested;
- send the phone's audio or camera back to the Mac;
- compress audio ([[210-why-raw-pcm-audio-in-v1]]);
- record or save anything.

**Up:** [[000-graph]]

**Links:** [[001-charter]] · [[110-functional-requirements-v1]] · [[inbox/any-network-access]] · [[inbox/typing]] · [[304-pairing-and-auth]]
