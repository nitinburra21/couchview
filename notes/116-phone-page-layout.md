---
id: 116
title: Phone page layout
summary: The picture fills the screen; a floating ••• button opens a bar of movie keys, mode switch, Fit and stats; a first-tap overlay unlocks sound.
tags: [requirements, ui]
gate: 3
status: approved
created: 2026-09-25
---

# Phone page layout

**The picture is the page.** A `<canvas>` letterboxed to fit, black around it,
and nothing else on screen while watching.

- **Start overlay** on load: "Tap to connect". That first tap is the user
  gesture iOS requires before sound can play ([[202-why-phone-web-page-not-native-app]]).
  Error states replace it, e.g. "Certificate not trusted", "Pairing code
  expired", "Mac stopped".
- **••• button** (a corner, semi-transparent) toggles a **bar**: ⏯ media
  play/pause · Space · ← · → · Esc · F · 🔉 · 🔊 · mode (Direct/Trackpad) ·
  Fit · stats. The bar hides itself after 4 s idle.
- **Stats** (optional overlay): fps, Mbps, playout delay, dropped frames.
  This is the view that makes [[117-nonfunctional-requirements]] observable.

It is meant to be added to the Home Screen (`apple-mobile-web-app-capable`,
**no manifest**, token in the URL, as couchpad learned). It keeps the screen
awake with the Wake Lock API, and sets `navigator.audioSession.type =
"playback"` so the silent switch doesn't mute the film ([[402-ios-audio-session-and-silent-switch]]).

**Up:** [[000-graph]]

**Links:** [[111-touch-modes]] · [[117-nonfunctional-requirements]] · [[202-why-phone-web-page-not-native-app]] · [[402-ios-audio-session-and-silent-switch]] · [[110-functional-requirements-v1]]
