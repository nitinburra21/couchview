---
id: 508
title: A restart was refused the port
summary: Restarting couchview right after a viewer disconnected failed with "Address already in use" because the closed connection sat in TIME_WAIT; SO_REUSEADDR fixes it and still refuses a second live copy.
tags: [bug, network]
gate: 5
status: approved
created: 2026-12-20
---

# A restart was refused the port

Restarting couchview within ~30 s of a connection closing failed with `bind … Address already in use (errno 48)`, though nothing was listening.

**Why:** the side that closes a TCP connection keeps it in TIME_WAIT for 2×MSL (about 30 s on macOS), so late packets can't land in a new connection. With `reuseAddress: false`, the kernel refuses to bind a port that has any TIME_WAIT socket on it. It never showed on the LAN because restarts there were rare. Behind `tailscale serve` ([[411-reaching-couchview-over-tailscale]]), every page load is a proxied local connection, so any quick restart hit it.

**Fix:** `reuseAddress: true` in `Server.swift`. On macOS, SO_REUSEADDR only allows binding over TIME_WAIT. Two *listening* sockets still conflict, so a second couchview is still refused (verified both).

**Class of bug:** a default that is right for clients and wrong for servers. Almost every server wants SO_REUSEADDR. The safety a single-instance check gives comes from the listening socket, not from TIME_WAIT.

**Up:** [[000-graph]]

**Links:** [[411-reaching-couchview-over-tailscale]] · [[208-why-hummingbird-server]] · [[500-test-strategy]] · [[507-manual-test-checklist]]
