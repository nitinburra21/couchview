---
id: 502
title: Deep JSON crashed the app — before auth
summary: A 3.6 KB message of 600 nested objects overflowed JSONSerialization's recursion and killed couchview; because the hello is parsed too, anyone on the Wi-Fi could do it. A linear depth pre-scan (max 8) now runs first. Class — recursive parser on untrusted input.
tags: [testing, bug, security]
gate: 5
status: approved
created: 2026-09-25
---

# Deep JSON crashed the app — before auth

**Symptom.** The protocol suite's "hostile messages" step made the server vanish.
Every later check failed with "connection refused". Isolated:
`{"a":{"a":…` 600 deep, 3.6 KB, well under the 4 KB size limit → the process died.

**Cause.** `JSONSerialization` parses nested values recursively. Each level uses
some stack, and the thread running the WebSocket handler has far less stack than
the main thread. **The size limit didn't help**, because depth, not size, is
what costs stack. And the *hello* is parsed by the same function, so this
needed no token. It was a denial of service open to anyone on the network
([[115-threat-model]]).

**Fix.** `Command.nestingDepth` is a single loop over the bytes. It counts
`{`/`[` outside strings and has no recursion, so it can't overflow itself.
`parse` refuses anything deeper than 8 before JSON parsing starts. Our real
messages have depth 1. Tests: 600, 1,000 and 3,000 deep, brackets inside
strings, and escaped quotes.

**Class: a recursive algorithm fed untrusted input.** Limit *depth* as well as
size, and check it with an iterative pass before the recursive one.

**Up:** [[000-graph]]

**Links:** [[112-wire-protocol]] · [[115-threat-model]] · [[500-test-strategy]] · [[117-nonfunctional-requirements]] · [[304-pairing-and-auth]]
