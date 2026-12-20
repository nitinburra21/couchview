---
id: 412
title: One-command setup on a new Mac
summary: A new Mac is cloned and runs scripts/setup.sh, which does every machine step and lists only the steps macOS and Tailscale reserve for a person.
tags: [build-log, shipping, setup]
gate: 6
status: approved
created: 2026-12-20
---

# One-command setup on a new Mac

Setting up another Mac is clone, then `scripts/setup.sh`. The project's `CLAUDE.md` tells Claude Code on that Mac to run it, so "here's the repo link" is the whole request.

The script is idempotent: each step checks before acting, so it is safe to re-run after the person does a manual step. It does what a program may do: build tools, Tailscale via Homebrew, `swift build`. It *lists* what only a person may do. Signing in to Tailscale, granting Screen Recording and Accessibility ([[211-two-macos-permissions]]) and disabling key expiry are deliberately not scriptable. macOS and Tailscale keep these behind a human click so that malware can't grant them to itself.

Permissions are checked from the script's own process, because they attach to the terminal app that will run couchview, not to couchview. This is the same "responsible app" rule as [[211-two-macos-permissions]].

Each Mac gets its own token and its own `ts.net` name, so the phone holds one Home Screen icon per Mac ([[411-reaching-couchview-over-tailscale]]). Tailnet-wide settings (MagicDNS, HTTPS) are done once and never again.

**Up:** [[000-graph]]

**Links:** [[411-reaching-couchview-over-tailscale]] · [[211-two-macos-permissions]] · [[600-github-upload-plan]] · [[601-couchview-as-a-mac-app]] · [[304-pairing-and-auth]]
