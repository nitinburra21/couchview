---
id: HCW-15
title: Testing what needs permissions
summary: Replace only the boundaries — screen, mouse, certificate, phone — with stand-ins, run everything between them for real, and attack the real server; that found four bugs no unit test would.
tags: [hcw, testing]
gate: 7
status: approved
created: 2026-09-25
---

# Testing what needs permissions

**The problem.** The interesting parts need a screen-recording grant, an
accessibility grant, a trusted certificate and an iPhone. None of those fit in
a test run.

**The answer: stand-ins at the edges only** ([[408-testing-without-permissions]]):
`--test-pattern` (a synthetic screen, on the same host clock),
`COUCHVIEW_RECORD_INPUT=1` (prints commands instead of clicking), `--dev-http`
(loopback counts as secure), and a headless Chromium driven over the **DevTools
protocol**: a WebSocket you send `Page.navigate`, `Runtime.evaluate` and
`Input.dispatchTouchEvent` down. Everything in between is the shipping code.

**Four layers** ([[500-test-strategy]]): pure Swift and JS units (plus shared
golden bytes, [[HCW-04-a-binary-protocol-by-hand]]); **attacks on the real
server** (bad tokens, deep JSON, a 5,000-message burst, a raw socket that stops
reading, TLS refusals); a real browser decoding real H.264; and a manual
checklist for what only hands can judge ([[507-manual-test-checklist]]).

**Techniques worth reusing:** seeded fuzzing (failures replay), *property*
assertions ("every press has a release", "every gap restarts on a keyframe"),
Apple's own `security verify-cert` as the oracle for certificates, and process
RSS as the oracle for "memory stays bounded".

**General principle.** Test at the seams where the system meets the world, with
the world replaced by something you control. And when a failure depends on test
order, suspect the harness first ([[505-a-test-client-shared-a-connection-pool]]).

**Up:** [[000-graph]]

**Links:** [[500-test-strategy]] · [[408-testing-without-permissions]] · [[502-deep-json-crashed-the-app-before-auth]] · [[507-manual-test-checklist]] · [[505-a-test-client-shared-a-connection-pool]]
