---
id: 300
title: Module layout
summary: A pure CouchviewCore library (protocol, wire, mailbox, geometry, token, certificates) under a thin couchview executable that owns every Apple media/UI/event API; the page is plain JS modules.
tags: [architecture]
gate: 3
status: approved
created: 2026-09-25
---

# Module layout

**Rule: logic that doesn't need a permission lives in `CouchviewCore` and is
unit-tested. The executable only glues Apple APIs to it.** This is couchpad's
"pure core, one Quartz importer" rule, carried over.

```
Package.swift
Sources/CouchviewCore/        pure; depends on X509 only
  Command.swift     JSON → Command enum, clamping         [[112-wire-protocol]]
  Wire.swift        pack config/video/audio messages
  Mailbox.swift     per-viewer send queue + drop policy   [[305-backpressure-and-keyframes]]
  Geometry.swift    fractions → display points
  Keys.swift        key names → keycodes / media codes
  Token.swift       generate, constant-time compare       [[304-pairing-and-auth]]
  CertificateAuthority.swift  mint CA + server cert      [[307-certificate-lifecycle]]
  AVC.swift         codec string from avcC
  Options.swift     CLI parsing                           [[113-launch-contract]]
Sources/couchview/            the app; Apple frameworks
  main.swift · App.swift · PanelView.swift · AppModel.swift
  Controller.swift  start/stop state machine              [[306-concurrency-model]]
  Capture.swift     ScreenCaptureKit source
  TestPattern.swift synthetic source (same protocol)
  Encoder.swift     VideoToolbox session
  Server.swift      Hummingbird + TLS + /ws
  Viewer.swift      one connected phone: auth, inbound, sender task
  Injector.swift    CGEvent posting
  System.swift      permissions, host name, IPs, AirDrop, QR
web/                  served as-is; no build step
  index.html · style.css · app.js (wiring, DOM)
  wire.js · clock.js · player.js · touch.js · view.js · gestures.js (couchpad copy)
Tests/CouchviewCoreTests/     swift-testing
Tests/js/                     node --test, for the pure page modules
```

**Up:** [[000-graph]]

**Links:** [[301-data-model]] · [[302-pipeline]] · [[306-concurrency-model]] · [[112-wire-protocol]] · [[305-backpressure-and-keyframes]] · [[500-test-strategy]]
