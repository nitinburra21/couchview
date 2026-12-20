---
id: 200
title: Tech stack
summary: A Swift menu-bar app on the Mac (ScreenCaptureKit, VideoToolbox, CGEvent, Hummingbird over TLS) streams to a plain HTML/JS page on the iPhone (WebCodecs, Web Audio).
tags: [stack]
gate: 2
status: approved
created: 2026-09-25
---

# Tech stack

The system has two halves joined by one secure WebSocket. The Mac captures,
encodes and serves. The iPhone decodes, draws and sends touches back.

```
ScreenCaptureKit ─▶ VideoToolbox (H.264, hardware) ─┐
         └─ system audio (PCM) ─────────────────────┼─▶ wss:// over Wi-Fi ─▶ Safari: WebCodecs ─▶ <canvas>
CGEventPost ◀── touch messages (JSON) ◀─────────────┘                        Web Audio ─▶ speaker  
```

**Mac: Swift 6.2, built with SwiftPM from the command line (no Xcode).**

| Piece | Choice | Why |
|---|---|---|
| Language | Swift | [[201-why-swift-on-the-mac-not-python]] |
| Screen and audio capture | ScreenCaptureKit (Apple SDK) | [[203-why-screencapturekit]] |
| Video encoding | VideoToolbox H.264 (Apple SDK) | [[204-why-videotoolbox-h264]] |
| Input | CoreGraphics `CGEvent` (Apple SDK) | [[212-why-cgevent-from-swift]] |
| Server: page + socket + TLS | `hummingbird` 2 + `hummingbird-websocket` | [[208-why-hummingbird-server]] |
| Local certificate authority | `swift-certificates` | [[209-why-a-local-ca-with-swift-certificates]] |
| Window and QR code | SwiftUI `MenuBarExtra` + CoreImage QR (Apple SDK) | [[213-why-a-swiftui-menu-bar-app]] |

That means two third-party packages, both maintained by Apple or the Swift
Server Work Group. Everything else ships with macOS.

**iPhone: one HTML page, plain JavaScript, no framework, no build step, the same
as couchpad** ([[202-why-phone-web-page-not-native-app]]). WebCodecs
`VideoDecoder` for video ([[205-why-webcodecs-not-webrtc-or-mse]]), Web Audio
`AudioBufferSourceNode`s scheduled on one clock for sound ([[210-why-raw-pcm-audio-in-v1]]), and couchpad's
gesture code for touch ([[214-reuse-couchpads-gesture-recogniser]]).

**Dev:** `swift test` (swift-testing), `node --test` for the page's pure JS
modules (Node 26 is installed), and `swift-format`.

**Not used, on purpose:** WebRTC and MSE ([[205-why-webcodecs-not-webrtc-or-mse]]),
Python/pyobjc (couchpad's choice doesn't carry over; see
[[201-why-swift-on-the-mac-not-python]]), Vapor (a whole web
framework for one page and one socket), and `ffmpeg`/libx264 (software encoding
when the M4 has a hardware encoder).

**Up:** [[000-graph]]

**Links:** [[201-why-swift-on-the-mac-not-python]] · [[202-why-phone-web-page-not-native-app]] · [[205-why-webcodecs-not-webrtc-or-mse]] · [[207-secure-context-forces-https-on-the-lan]] · [[208-why-hummingbird-server]] · [[211-two-macos-permissions]]
