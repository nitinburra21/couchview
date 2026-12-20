---
id: 505
title: A test client shared a connection pool
summary: The protocol suite's first WebSocket after its HTTP probes died in 3 ms — not the server: Node's fetch and WebSocket share undici's keep-alive pool. HTTP probes now use node:http with no agent. Class — hidden shared state in test tooling.
tags: [testing, tooling]
gate: 5
status: approved
created: 2026-09-25
---

# A test client shared a connection pool

Two checks failed only when run after the HTTP probes: "no hello → closed after
5 s" closed in 20 ms with code 1006. Each probe followed by a WebSocket, each
in a **fresh** process, worked. All of them in **one** process failed. The server
was fine. Node's `fetch()` and `WebSocket` both run on undici, and they share
its keep-alive connection pool.

An earlier detour taught the same lesson from the other side. A loop that
restarted the server on the *same port* reported "server died", but the new
process had simply exited with code 2, "port in use"
([[113-launch-contract]] working as designed).

**Fix:** HTTP probes use `node:http` with `agent: false` and `Connection:
close`, and every run gets a random port.

**Class: hidden shared state in test tooling.** When a failure depends on test
*order*, suspect the test harness before the system under test. Reproduce in
isolation, then add the neighbours back one at a time.

**Up:** [[000-graph]]

**Links:** [[500-test-strategy]] · [[113-launch-contract]] · [[408-testing-without-permissions]]
