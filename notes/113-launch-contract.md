---
id: 113
title: Launch contract
summary: couchview (menu-bar app) or couchview --headless; flags --port, --test-pattern, --dev-http, --bitrate; exit 0 / 1 / 2.
tags: [requirements, cli]
gate: 3
status: approved
created: 2026-09-25
---

# Launch contract

`couchview` normally runs as the menu-bar app ([[114-menu-bar-panel-contract]]).
The same binary takes flags, for testing and for Terminal use:

| Flag | Meaning |
|---|---|
| `--headless` | no UI; starts at once and prints the URL and a text QR code. Ctrl-C stops it. |
| `--port N` | default **47900** |
| `--test-pattern` | a synthetic moving picture + 1 s beep instead of the screen. Needs no permissions ([[500-test-strategy]]). |
| `--dev-http` | plain HTTP, bound to **127.0.0.1 only**. A desktop browser counts `localhost` as secure, so WebCodecs works there without the CA ([[207-secure-context-forces-https-on-the-lan]]). |
| `--bitrate M` | megabits per second, 2–80, default 20 ([[204-why-videotoolbox-h264]]) |
| `--help` | usage |

**Exit codes:** `0` clean stop · `1` runtime failure (capture or encoder
refused to start) · `2` usage error or port in use.

**Up:** [[000-graph]]

**Links:** [[114-menu-bar-panel-contract]] · [[500-test-strategy]] · [[207-secure-context-forces-https-on-the-lan]] · [[300-module-layout]]
