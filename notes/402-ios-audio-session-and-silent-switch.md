---
id: 402
title: iOS audio — the silent switch, the first tap, and sleep
summary: Web Audio on iPhone is muted by the silent switch unless navigator.audioSession.type = "playback", can only start inside a tap, and the phone locks mid-film unless a Wake Lock is held.
tags: [build-log, audio, ios]
gate: 4
status: approved
created: 2026-09-25
---

# iOS audio — the silent switch, the first tap, and sleep

Three iPhone rules that would each make "movies with sound" fail silently:

1. **Silent switch.** By default Safari treats Web Audio like game sounds and
   the ring/silent switch mutes them. Setting `navigator.audioSession.type =
   "playback"` (Safari 16.4+) makes it count as media, so the switch no longer
   mutes it. `<video>` gets this for free. Our [[210-why-raw-pcm-audio-in-v1|scheduled buffers]] don't.
2. **The first tap.** An `AudioContext` created or resumed outside a user
   gesture stays `suspended`. That's why the page opens on "Tap to connect"
   ([[116-phone-page-layout]]). The tap does three jobs: unlock audio, set the
   session type, and request the wake lock.
3. **Sleep.** Watching means not touching, and iOS locks after 30 s without a
   touch. `navigator.wakeLock.request("screen")` prevents that. It's
   re-requested whenever the page becomes visible again, because iOS drops it
   in the background.

None of these can be tested outside a real iPhone, so all three are on
[[507-manual-test-checklist]].

**Up:** [[000-graph]]

**Links:** [[116-phone-page-layout]] · [[210-why-raw-pcm-audio-in-v1]] · [[202-why-phone-web-page-not-native-app]] · [[507-manual-test-checklist]]
