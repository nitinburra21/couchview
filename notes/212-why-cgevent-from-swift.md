---
id: 212
title: Why CGEvent, called straight from Swift
summary: The same Quartz call couchpad made through pyobjc, now native — plus absolute positioning, which couchpad never needed.
tags: [stack, decision, input]
gate: 2
status: approved
created: 2026-09-25
---

# Why CGEvent, called straight from Swift

Couchpad posted input through Quartz's `CGEventPost` from Python. Couchview
makes the same call, this time straight from Swift. That keeps everything
couchpad learned: click counts for double-click, and media keys being
system-defined events rather than key events.

What's new is **absolute** positioning. In [[111-touch-modes|direct-touch mode]],
a tap at a point on the video must become a click at the matching point on the
Mac. The phone undoes its own pinch-zoom and letterboxing and sends the point as a
*fraction* of the picture (0–1). The Mac multiplies that by the display's bounds
in points, so Retina scale never crosses the wire, and it clamps whatever
arrives ([[112-wire-protocol]]).

**Up:** [[000-graph]]

**Links:** [[111-touch-modes]] · [[211-two-macos-permissions]] · [[112-wire-protocol]] · [[214-reuse-couchpads-gesture-recogniser]]
