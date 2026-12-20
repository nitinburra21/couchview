---
id: 002
title: Open questions — resolved at Gate 3
summary: All six Gate 2 questions resolved with their proposed defaults (Nitin approved all gates on 2026-09-25); one stays a manual check.
tags: [meta]
gate: 3
status: approved
created: 2026-09-25
---

# Open questions — resolved at Gate 3

Nitin approved every gate up front on 2026-09-25, so each question was settled
with its proposed default:

1. **Sound**: plays on the phone. The Mac isn't muted by couchview. Whether
   ScreenCaptureKit still captures with the Mac muted is a **manual check**
   ([[507-manual-test-checklist]]). If it does, you just press mute on the Mac.
2. **Default mode**: direct touch ([[111-touch-modes]]).
3. **Resolution**: native, capped at 2560 wide, up to 60 fps, 20 Mbps default
   ([[117-nonfunctional-requirements]]).
4. **Zoom**: yes, two fingers, local only ([[111-touch-modes]]).
5. **iOS floor**: 16.4. Nitin's exact iPhone and iOS version are still unknown.
6. **CA delivery**: AirDrop, with the fingerprint shown ([[307-certificate-lifecycle]]).

**Up:** [[000-graph]]

**Links:** [[001-charter]] · [[111-touch-modes]] · [[117-nonfunctional-requirements]] · [[307-certificate-lifecycle]] · [[507-manual-test-checklist]]
