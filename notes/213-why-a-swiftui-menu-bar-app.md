---
id: 213
title: Why a SwiftUI menu-bar app
summary: A menu-bar icon with Start/Stop, the QR code and permission status — native SwiftUI, no web view, since the Mac side is already Swift.
tags: [stack, decision, ui]
gate: 2
status: approved
created: 2026-09-25
---

# Why a SwiftUI menu-bar app

Couchpad needed pywebview to show a window from Python. In Swift, SwiftUI's
`MenuBarExtra` gives a menu-bar icon with a small panel for free. The panel
holds a Start/Stop control, the pairing QR code (CoreImage's built-in
`CIQRCodeGenerator`, so no QR library is needed), the two
[[211-two-macos-permissions|permission]] states, and "Send certificate to
iPhone" ([[209-why-a-local-ca-with-swift-certificates]]).

A menu-bar app also suits the use case. It sits out of the way while a
movie plays full screen, and it can leave out the Dock icon.

**Up:** [[000-graph]]

**Links:** [[200-tech-stack]] · [[211-two-macos-permissions]] · [[209-why-a-local-ca-with-swift-certificates]] · [[304-pairing-and-auth]]
