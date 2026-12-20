---
id: 404
title: Pinned WebSocket versions
summary: swift-websocket 1.6 uses Span.bytes, which the Command Line Tools' Swift 6.2 marks macOS-26-only, so hummingbird-websocket is pinned to 2.6.x and swift-websocket to < 1.6.
tags: [build-log, dependencies]
gate: 4
status: approved
created: 2026-09-25
---

# Pinned WebSocket versions

The first build failed deep inside a dependency: `'bytes' is only available in
macOS 26.0 or newer`, in swift-websocket 1.6's outbound writer. That code uses
the new `Span` type behind `#if compiler(>=6.2)`, and the SDK marks
`Span.bytes` as macOS 26 only, but our target is macOS 14.

Two ways out: raise couchview's minimum macOS to 26, or use the version just
before `Span` arrived. Raising the floor to fix a dependency's bug is backwards,
so `Package.swift` pins `hummingbird-websocket` to `2.6.x` (the last one that
accepts swift-websocket < 1.6) and `swift-websocket` to `1.3.1..<1.6.0`.

**Unpin when** a swift-websocket release guards that code with `@available`, or
when Nitin's Command Line Tools update. Check it with `swift package update && swift build`.

**Up:** [[000-graph]]

**Links:** [[208-why-hummingbird-server]] · [[200-tech-stack]] · [[409-swift-testing-needs-the-framework-path]]
