---
id: 114
title: Menu-bar panel contract
summary: What the panel shows and does — state, Start/Stop, QR + URL, permissions with fix buttons, certificate send/reveal + fingerprint, quality, new code, quit.
tags: [requirements, ui]
gate: 3
status: approved
created: 2026-09-25
---

# Menu-bar panel contract

The menu-bar icon (a TV glyph, filled while a phone is watching) opens a panel.
From top to bottom:

1. **State:** Stopped · Waiting for iPhone · Streaming to <phone> + fps/Mbps.
2. **Start / Stop.** Stop closes the port ([[110-functional-requirements-v1|R2]]).
3. **QR code + URL** (`https://<name>.local:47900/#k=…`), shown while running.
4. **Permissions:** Screen Recording and Accessibility, each ✓ or an "Open
   Settings" button ([[211-two-macos-permissions]]).
5. **iPhone setup:** "Send certificate via AirDrop…", "Show in Finder", and
   the CA's SHA-256 fingerprint to compare on the phone ([[307-certificate-lifecycle]]).
6. **Quality:** Balanced 12 · High 20 · Max 35 Mbps, changeable live.
7. **New pairing code**, **Quit**.

It's a SwiftUI `MenuBarExtra` with the `.window` style ([[213-why-a-swiftui-menu-bar-app]]).
There's no Dock icon (`LSUIElement`).

**Up:** [[000-graph]]

**Links:** [[213-why-a-swiftui-menu-bar-app]] · [[211-two-macos-permissions]] · [[307-certificate-lifecycle]] · [[304-pairing-and-auth]] · [[110-functional-requirements-v1]]
