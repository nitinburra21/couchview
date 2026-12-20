---
id: 306
title: Concurrency model
summary: Main actor for UI; a Controller actor serialises start/stop; capture and encoder callbacks run on their own queues and push synchronously into a locked Mailbox; one sender task and one reader task per viewer.
tags: [architecture, concurrency]
gate: 3
status: approved
created: 2026-09-25
---

# Concurrency model

| Where | Runs on | Why |
|---|---|---|
| UI, `AppModel` | main actor | SwiftUI requires it |
| `Controller` | an actor | start/stop can't overlap (couchpad bug 506) |
| capture video/audio | SCK's serial queues | ScreenCaptureKit's delegate model |
| encoder output | VideoToolbox's thread | its callback |
| `Mailbox.push` | *whichever thread calls*, under a lock | see below |
| sender | one `Task` per viewer | awaits `ws.write`, which is the backpressure |
| reader + `Injector` | the viewer's handler task; injector is an actor | inputs keep their order |

**Why the mailbox is a lock and not an actor:** video frames must reach the
phone *in order*. Spawning a `Task { await actor.push }` per frame gives no
ordering guarantee between tasks. A synchronous push under a `Mutex`, called
directly from the encoder callback, keeps order, never blocks for long, and
wakes the sender through a continuation.

**Start order:** certificates → source prepared (this is where a missing
permission shows up) → encoder → capture running → **port bound**. The port is
acquired *last among the things that can fail*, so a failed start leaves no
port open (couchpad bug 505). Stop runs in reverse.

**Up:** [[000-graph]]

**Links:** [[305-backpressure-and-keyframes]] · [[301-data-model]] · [[302-pipeline]] · [[304-pairing-and-auth]] · [[201-why-swift-on-the-mac-not-python]]
