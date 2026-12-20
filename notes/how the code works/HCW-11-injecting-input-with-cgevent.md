---
id: HCW-11
title: Injecting input with CGEvent
summary: Fractions from the phone become display points, then real Quartz mouse, scroll, key and media events posted into the HID stream — with the event-type rules macOS silently enforces.
tags: [hcw, macos, input]
gate: 7
status: approved
created: 2026-09-25
---

# Injecting input with CGEvent

**What it is** (`Injector.swift`). Every `Command` becomes one or more
`CGEvent`s posted at `.cghidEventTap`, which is the same stream a real mouse
feeds, so every app sees it.

**The rules you only learn by breaking them:**
- **Positions arrive as fractions** (0–1) of the picture. The Mac multiplies by
  `CGDisplayBounds` (points, not pixels), so Retina, zoom and letterboxing never
  cross the wire ([[212-why-cgevent-from-swift]]).
- **Double-click is a field, not timing.** Set `mouseEventClickState = 2` on the
  second click. macOS won't infer it.
- **Dragging is a different event type.** With the button down, a move must be
  `leftMouseDragged`, not `mouseMoved`, or apps never see a drag. The injector
  tracks which buttons it holds.
- **Scroll in pixel units** for smoothness. `wheel1` is vertical.
- **Media keys aren't keys.** Play/pause and volume are `NSEvent`s of type
  `systemDefined`, subtype 8, with the key code packed into `data1`.
- **Arrow keys** carry the fn and numpad flags, as on a real keyboard.
- **Silent failure.** Without Accessibility, `post` just does nothing
  ([[211-two-macos-permissions]]).

**Safety.** The injector only ever sees a `Command` built by `Command.parse`:
clamped numbers and keys from a fixed list. The phone can't name an app, a
file or a shell command.

**General principle.** When you impersonate hardware, copy the hardware's whole
signal (types, flags, counts), not just the obvious part.

**Up:** [[000-graph]]

**Links:** [[212-why-cgevent-from-swift]] · [[211-two-macos-permissions]] · [[112-wire-protocol]] · [[HCW-12-touch-as-pure-functions]] · [[HCW-10-pairing-and-authentication]]
