---
id: 110
title: Functional requirements v1
summary: R1–R16 — start/stop, pair by QR, trust the CA, stream picture+sound, two touch modes, zoom, movie keys, reconnect, permissions visible.
tags: [requirements]
gate: 3
status: approved
created: 2026-09-25
---

# Functional requirements v1

Each requirement can be tested. The tests cite these numbers.

| # | Requirement |
|---|---|
| R1 | A menu-bar icon opens a panel with Start/Stop ([[114-menu-bar-panel-contract]]). |
| R2 | While stopped, no port is open. |
| R3 | The panel shows a QR code whose URL carries a secret pairing token ([[304-pairing-and-auth]]). |
| R4 | "New pairing code" makes the old URL useless and disconnects the current phone. |
| R5 | "Send certificate to iPhone" AirDrops the CA; the panel shows its fingerprint ([[307-certificate-lifecycle]]). |
| R6 | The phone shows the main display live at up to 60 fps ([[302-pipeline]]). |
| R7 | The phone plays the Mac's system sound, in sync with the picture ([[303-av-sync]]). |
| R8 | Direct-touch mode: tap = click there, double-tap = double-click, hold = right-click, hold+drag = drag, swipe = scroll ([[111-touch-modes]]). |
| R9 | Trackpad mode: couchpad's gestures, unchanged ([[214-reuse-couchpads-gesture-recogniser]]). |
| R10 | Two fingers zoom and pan the picture locally; "Fit" resets it. |
| R11 | Movie keys: play/pause (media), Space, ←, →, Esc, F, volume −/+ ([[116-phone-page-layout]]). |
| R12 | A wrong or missing token gets no picture and no control. |
| R13 | A second phone replaces the first; the first is told why and doesn't reconnect ([[304-pairing-and-auth]]). |
| R14 | A dropped connection reconnects on its own, and nothing stays pressed on the Mac. |
| R15 | Missing Screen Recording or Accessibility is shown in the panel, not failed silently ([[211-two-macos-permissions]]). |
| R16 | `--test-pattern` streams a synthetic picture and tone, needing no permissions ([[113-launch-contract]]). |

**Up:** [[000-graph]]

**Links:** [[111-touch-modes]] · [[112-wire-protocol]] · [[114-menu-bar-panel-contract]] · [[116-phone-page-layout]] · [[117-nonfunctional-requirements]] · [[103-non-goals-v1]]
