# couchview — project-local CLAUDE.md

Watch and control your whole Mac screen from your iPhone, over the home Wi-Fi.
It needs to be good enough to watch movies. Workflow rules: `../CLAUDE.md`.
**Always read `notes/000-graph.md` next, then only the notes the load set names for the task.**

## Setting up on a new Mac (do this first if `.build/` does not exist)

The person cloned this repo to use couchview on this Mac from their iPhone, anywhere.
1. Run `scripts/setup.sh`. It installs/checks Apple's build tools and Tailscale, builds,
   and checks permissions. Re-run it after each step it hands to the person.
2. Relay its "Left for you" list in plain words. Those steps need a person:
   Tailscale sign-in (same account as the iPhone), Screen Recording and Accessibility
   for the terminal app, Disable key expiry in the Tailscale admin console.
3. When it prints nothing left but key expiry, run `scripts/remote.sh` in the background
   and give the person the `https://….ts.net/#k=…` link. The first page load takes ~30 s.
4. The link is a password: show it only to the person. Never use `tailscale funnel`.
Why and details: [[412-one-command-setup-on-a-new-mac]] · [[411-reaching-couchview-over-tailscale]].

## Gate tracker

| Gate | What | Status |
|---|---|---|
| 1 | Name and home | done — 2026-09-25 |
| 2 | Tech stack | approved by Nitin — 2026-09-25 |
| 3 | Skeleton | done — 2026-09-25 (pre-approved) |
| 4 | Build | done — 2026-09-25 (pre-approved); real capture verified: 2560×1440, H.264 High 5.1, ~57 fps, audio |
| 5 | Test hard | done — 2026-09-25; 476 cases + ~57k fuzz ops; 4 real bugs (501–504) + 1 harness lesson (505) |
| 6 | Ship | done — 2026-09-25; README, LICENSE, .gitignore, repo published **private** at github.com/nitinburra21/couchview on 2026-12-20, 601 app bundle |
| 7 | Teach it back | done — 2026-09-25; HCW-00…15 + HCW-99 |

**Approval note:** Nitin approved Gate 2 and pre-approved every later gate on
2026-09-25 ("i approve of all future gates also build the whole thing"). Gate
summaries are kept here so they can be reviewed after the fact.

**Current state:** all gates closed. Next real-world steps, all Nitin's:
`scripts/make-signing-identity.sh` (asks for his password once) →
`scripts/build.sh --install` → [[507-manual-test-checklist]] on the iPhone.

Run: `swift build && .build/debug/couchview` (menu bar), or `--headless [--test-pattern]`.
Test: `scripts/test.sh` (Swift + JS + protocol + headless browser).

## Decisions log (one line each; the note holds the why)

- 2026-09-25 — Name `couchview`, a sister project to couchpad (`~/coding-RECOVERED/projects/couchpad`), whose inbox parked this idea ([[001-charter]]).
- 2026-09-25 — Nitin: the iPhone runs a web page, not a native app. No Xcode, no signing ([[202-why-phone-web-page-not-native-app]]).
- 2026-09-25 — Swift on the Mac, because the media APIs are the core of the project ([[201-why-swift-on-the-mac-not-python]]).
- 2026-09-25 — Capture with ScreenCaptureKit, encode H.264 in hardware with VideoToolbox (no B-frames), decode with WebCodecs, send over a WebSocket ([[203-why-screencapturekit]] · [[204-why-videotoolbox-h264]] · [[205-why-webcodecs-not-webrtc-or-mse]] · [[206-why-websocket-for-the-stream]]).
- 2026-09-25 — WebCodecs only runs on HTTPS pages, so v1 already has TLS, signed by a local CA name-constrained to `.local` and private IPs ([[207-secure-context-forces-https-on-the-lan]] · [[307-certificate-lifecycle]]).
- 2026-09-25 — Gate 3: raw PCM audio scheduled with AudioBufferSourceNodes (not an AudioWorklet), and one playout clock for audio and video ([[210-why-raw-pcm-audio-in-v1]] · [[303-av-sync]]).
- 2026-09-25 — Gate 3: CA keys stored as 0600 files, not in the Keychain ([[307-certificate-lifecycle]]).
- 2026-09-25 — Open questions resolved with their defaults: direct touch by default, pinch zoom, 20 Mbps, AirDrop for the CA ([[002-open-questions]]).
- 2026-09-25 — Pinned hummingbird-websocket 2.6.x / swift-websocket <1.6 ([[404-pinned-websocket-versions]]).
- 2026-09-25 — Mailbox is a lock, not an actor (keeps item order); encoder lock is recursive ([[306-concurrency-model]] · [[407-the-encoder-callback-can-reenter]]).
- 2026-09-25 — Gate 5: JSON nesting capped at 8 before parsing; this fixed a crash that could be triggered before auth ([[502-deep-json-crashed-the-app-before-auth]]).
- 2026-09-25 — Stable signing needs a one-time trusted self-made identity; ad-hoc is the fallback ([[410-an-untrusted-certificate-cannot-sign-code]] · [[601-couchview-as-a-mac-app]]).
- 2026-12-20 — Remote access via Tailscale serve in front of loopback couchview, not a widened CA (`scripts/remote.sh`, [[411-reaching-couchview-over-tailscale]]).
- 2026-12-20 — New Macs: clone + `scripts/setup.sh`, driven by Claude from this file ([[412-one-command-setup-on-a-new-mac]]).
