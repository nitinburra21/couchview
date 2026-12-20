---
id: 405
title: exit() from a concurrency thread hung
summary: --headless called exit(2) from a Swift Task while the main thread sat in dispatchMain(); the process hung. Exiting via DispatchQueue.main fixed it.
tags: [build-log, concurrency, bug]
gate: 4
status: approved
created: 2026-09-25
---

# exit() from a concurrency thread hung

`couchview --headless` on a busy port printed "could not open the port" and then
**never exited**. The exit call was made from inside a `Task`, on one of Swift's
cooperative-pool threads, while the main thread was parked in `dispatchMain()`.
`exit()` runs `atexit` handlers and static destructors on the calling thread.
Some of those waited on something the parked world would never deliver.

The fix is `Headless.leave(code)`: flush stdout and stderr, then
`DispatchQueue.main.async { exit(code) }`. The process leaves from the thread
that owns the run loop. Found because the test that checks exit code 2
([[113-launch-contract]]) hung instead of failing.

General principle: process-level actions (exit, signal handling, UI) belong on
the main thread, and asynchronous code should *ask* the main thread to do them.

**Up:** [[000-graph]]

**Links:** [[113-launch-contract]] · [[306-concurrency-model]] · [[500-test-strategy]]
