---
id: 406
title: A WebSocket stream can be iterated only once
summary: The first viewer loop read the hello in a child task and then made a second iterator — which silently yields nothing; the fix is one iterator plus a timer that closes the socket if no hello comes.
tags: [build-log, network, concurrency]
gate: 4
status: approved
created: 2026-09-25
---

# A WebSocket stream can be iterated only once

The first design raced two child tasks: "read one message" and "sleep 5 s". It
then carried on with a *new* iterator for the input loop. Hummingbird's
`WebSocketInboundStream` allows exactly one iterator. Its source says a second
`makeAsyncIterator()` returns "an iterator that returns nothing". The input loop
would have ended at once, with no error, and every touch would have vanished.

The fix is **one iterator, used twice**. A plain `Task` waits 5 s and then
*closes the socket*. Closing ends the pending `next()` with `nil`, which fails
the hello check, and the viewer is dropped
([[304-pairing-and-auth]]). A good hello cancels the timer. The same iterator
then drives the input loop. The sender runs as a separate task over the
[[305-backpressure-and-keyframes|mailbox]].

General principle: many async streams are single-consumer. Before building a
race around one, read how it behaves on a second iteration.

**Up:** [[000-graph]]

**Links:** [[304-pairing-and-auth]] · [[306-concurrency-model]] · [[305-backpressure-and-keyframes]] · [[208-why-hummingbird-server]]
