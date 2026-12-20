---
id: HCW-13
title: Concurrency without surprises
summary: Actors where order of operations matters (start/stop), a lock where order of *items* matters (the mailbox), and three traps met for real — re-entrant callbacks, single-use streams, exit() off the main thread.
tags: [hcw, concurrency, swift]
gate: 7
status: approved
created: 2026-09-25
---

# Concurrency without surprises

**The map** ([[306-concurrency-model]]): the UI is on the main actor; `Controller`
is an **actor**, so Start and Stop can never overlap; capture runs on SCK's
serial queues; the encoder calls back on VideoToolbox's thread; each viewer has
one **sender task** and one **reader loop**.

**Actor or lock?** An actor serialises *calls*, but each call from a callback
needs its own `Task`, and **Tasks don't run in the order they were created**.
Video frames must stay in order, so the `Mailbox` is a class with an `NSLock`.
`push` is synchronous (the encoder callback calls it directly), and `next()`
suspends with a continuation until there's something to send.

**The three traps met for real:**
1. **Re-entrancy** ([[407-the-encoder-callback-can-reenter]]): VideoToolbox can
   call the output handler *inside* `EncodeFrame`, and that handler can reach
   `requestKeyFrame()`, on the same thread and the same lock. `NSLock` would
   deadlock, so the encoder uses `NSRecursiveLock`.
2. **Single-use streams** ([[406-a-websocket-stream-iterates-once]]): the
   WebSocket's inbound stream allows one iterator. A second one silently yields
   nothing. Use one iterator, and a timer that *closes the socket* to end the wait.
3. **exit() from a Task** ([[405-exit-from-a-concurrency-thread-hung]]) hung in
   atexit handlers. Leave via `DispatchQueue.main`.

**Start order as a concurrency rule:** acquire the port *last*, and release in
reverse. A failed start leaves nothing behind.

**General principle.** Pick the tool by what must be ordered: calls (actor),
items (a queue under a lock), or lifetimes (acquire last, release first).

**Up:** [[000-graph]]

**Links:** [[306-concurrency-model]] · [[407-the-encoder-callback-can-reenter]] · [[406-a-websocket-stream-iterates-once]] · [[405-exit-from-a-concurrency-thread-hung]] · [[HCW-05-backpressure-drop-to-a-keyframe]]
