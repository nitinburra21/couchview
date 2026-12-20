---
id: 504
title: Capture errors were swallowed
summary: ScreenCapture had an onError hook that nothing set, so if macOS stopped the capture the phone would show a frozen picture forever; the Controller now stops cleanly and the panel says why. Class — an error path with no listener.
tags: [testing, bug, macos]
gate: 5
status: approved
created: 2026-09-25
---

# Capture errors were swallowed

**Found by** reading the code for the Gate 5 failure modes ("permission
revoked while running", "display disconnected"). No test could trigger it
without revoking Nitin's real permission.

**Cause.** `SCStreamDelegate.stream(_:didStopWithError:)` called `onError`, but
nothing ever assigned `onError`. So if macOS stopped the stream, capture would
end, the encoder would get no more frames, and the phone would keep the last
picture. It would look like a paused film, with nothing to say otherwise.
That's the silent failure [[211-two-macos-permissions]] warns about.

**Fix.** `Controller.start` wires `onError` to `captureFailed`. That records
`lastError`, stops everything (so the phone gets `bye stopped`), prints the
reason in `--headless`, and the panel shows it in red
([[114-menu-bar-panel-contract]]).

**Class: an error path with no listener.** An optional callback that defaults
to "do nothing" turns failures into silence. Either make it required, or test
that it's set.

**Up:** [[000-graph]]

**Links:** [[211-two-macos-permissions]] · [[306-concurrency-model]] · [[114-menu-bar-panel-contract]] · [[507-manual-test-checklist]]
