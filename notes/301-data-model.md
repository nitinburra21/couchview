---
id: 301
title: Data model
summary: Command (closed enum of inputs), MediaMessage (config/video/audio), Mailbox state, AppState, and the on-disk files in Application Support.
tags: [architecture]
gate: 3
status: approved
created: 2026-09-25
---

# Data model

- **`Command`**: a closed enum, one case per inbound message in
  [[112-wire-protocol]]. It's built only by `Command.parse`, which clamps
  values, so the injector never sees a raw number from the phone.
- **`MediaMessage`**: `.config(w,h,codec,avcC)` · `.video(key,pts,data)` ·
  `.audio(pts,rate,channels,pcm)`. `Wire.pack` turns one into bytes.
- **`Mailbox`**: a per-viewer queue plus the drop state (`needKey`, byte
  counts). It's pure, so it's tested without a socket ([[305-backpressure-and-keyframes]]).
- **`AppState`**: `stopped` · `waiting(url)` · `streaming(peer)` · `failed(reason)` ([[306-concurrency-model]]).
- **`Injector`**: a protocol (`tap`, `press`, `move`, `scroll`, `key`, `media`,
  `releaseAll`), so tests pass a recorder instead of a CGEvent poster.

**On disk**, `~/Library/Application Support/couchview/`: `token` · `ca.pem` ·
`ca-key.pem` · `server.pem` · `server-key.pem`. Key files are mode 0600
([[307-certificate-lifecycle]]).

**Up:** [[000-graph]]

**Links:** [[112-wire-protocol]] · [[305-backpressure-and-keyframes]] · [[306-concurrency-model]] · [[307-certificate-lifecycle]] · [[300-module-layout]]
