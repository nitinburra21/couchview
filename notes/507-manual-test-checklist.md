---
id: 507
title: Manual test checklist — real iPhone, real hands
summary: What no automated test here can check — Safari on iOS, the certificate install, sound and the silent switch, sleep, lip sync by eye, touch feel, permissions in the .app, and whether capture survives a muted Mac.
tags: [testing, manual]
gate: 5
status: approved
created: 2026-09-25
---

# Manual test checklist — real iPhone, real hands

Tick these on Nitin's own iPhone. Each one names the note it would fail.

**Setup**
- [ ] `scripts/make-signing-identity.sh` once, then `scripts/build.sh --install` ([[410-an-untrusted-certificate-cannot-sign-code]]).
- [ ] Open couchview, then Start. Grant Screen Recording and Accessibility; the panel shows ✓ for both ([[211-two-macos-permissions]]).
- [ ] "Send certificate via AirDrop…" → install the profile → turn on full trust. The fingerprint in Settings matches the panel ([[307-certificate-lifecycle]]).
- [ ] Scan the QR code. The page opens with **no** certificate warning ([[207-secure-context-forces-https-on-the-lan]]).
- [ ] Share → Add to Home Screen. Opening it from there is full screen and still connects ([[116-phone-page-layout]]).

**Picture and sound**
- [ ] A YouTube or VLC film at 1080p60 plays smoothly with the stats overlay on: fps ≈ 60, dropped ≈ 0 ([[117-nonfunctional-requirements]]).
- [ ] Lip sync looks right; with `--test-pattern`, the white flash and the beep coincide ([[303-av-sync]]).
- [ ] Sound plays with the **silent switch on** ([[402-ios-audio-session-and-silent-switch]]).
- [ ] Mute the Mac with its keyboard: does the phone still have sound? Record the answer in [[002-open-questions]].
- [ ] Leave the phone untouched for 2 minutes: the screen doesn't lock ([[402-ios-audio-session-and-silent-switch]]).
- [ ] Lock and unlock the phone: it reconnects by itself.

**Touch**
- [ ] Tap a Finder icon: it selects. Double-tap: it opens. Hold: context menu. Hold + drag: moves the icon ([[111-touch-modes]]).
- [ ] Swipe on a web page: it scrolls in the direction the finger moves. Check with natural scrolling on and off.
- [ ] Pinch to zoom, then tap a small target precisely. "Fit" resets.
- [ ] Trackpad mode feels like couchpad ([[214-reuse-couchpads-gesture-recogniser]]).
- [ ] ⏯, ← → and the volume keys work in the Music app, QuickTime and a browser video.

**Edges**
- [ ] A second phone takes over; the first says "Another device is watching" ([[304-pairing-and-auth]]).
- [ ] "New pairing code" kicks the phone, and the old bookmark no longer connects.
- [ ] Switch the Mac to another Wi-Fi network, then Stop/Start: the certificate is re-issued and the phone still trusts it.
- [ ] Revoke Screen Recording while streaming: the panel shows the error, and the phone says "stopped" ([[504-capture-errors-were-swallowed]]).

**Up:** [[000-graph]]

**Links:** [[500-test-strategy]] · [[402-ios-audio-session-and-silent-switch]] · [[111-touch-modes]] · [[307-certificate-lifecycle]] · [[211-two-macos-permissions]]
