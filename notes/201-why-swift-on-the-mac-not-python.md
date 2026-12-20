---
id: 201
title: Why Swift on the Mac, not Python
summary: Couchpad picked Python because it only posted a few events; here the core is a 60 fps media pipeline in Apple frameworks that Swift calls natively.
tags: [stack, decision]
gate: 2
status: approved
created: 2026-09-25
---

# Why Swift on the Mac, not Python

Couchpad used Python because its Mac side was small. It received a message and
posted one event. Its note on the decision said that "Swift's real edge is
packaging". Here Swift has another edge: the **media APIs are the product**.

Every frame, 60 times a second, [[203-why-screencapturekit|ScreenCaptureKit]]
hands over a GPU-backed `CMSampleBuffer`. [[204-why-videotoolbox-h264|VideoToolbox]]
compresses it in a callback, and the resulting NAL units have to be framed and
sent. In Python that means crossing the pyobjc bridge several times per frame,
under the GIL. pyobjc's CoreMedia and VideoToolbox bindings are also thin and
rarely used, so every crash would come down to "is this the binding or is it me?"
In Swift these are ordinary typed calls, and Swift 6's strict concurrency checks
the capture thread, the encoder callback and the socket at compile time.

The cost is a second language, but Nitin has already written Swift in hovrly. It
also fixes packaging for free, because a real `.app` owns its
[[211-two-macos-permissions|permissions]].

**Up:** [[000-graph]]

**Links:** [[200-tech-stack]] · [[203-why-screencapturekit]] · [[204-why-videotoolbox-h264]] · [[211-two-macos-permissions]] · [[306-concurrency-model]]
