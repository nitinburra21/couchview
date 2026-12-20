---
id: 304
title: Pairing and auth
summary: A persistent 128-bit token in the URL fragment, sent as the first message, checked in constant time; one viewer, newest wins; release-all on every session end.
tags: [architecture, security]
gate: 3
status: approved
created: 2026-09-25
---

# Pairing and auth

TLS proves to the phone *that this is the Mac*. The token proves to the Mac
*that this is Nitin's phone*.

- **Token**: 16 random bytes, base64url, stored in `token`. It survives
  restarts, so the Home Screen bookmark keeps working. "New pairing code"
  replaces it and kicks the current viewer (`bye new-code`).
- **In the URL fragment** (`#k=…`): the fragment is never sent in HTTP
  requests or logs. The page reads it and sends `hello{token}` as its first
  WebSocket message.
- **Checked in constant time**, so response timing gives away nothing. With a
  wrong token or no hello within 5 s: `bye bad-token`, then close. **No media
  is sent before a good hello.**
- **One viewer, newest wins**: a second good hello sends `bye replaced` to the
  first, which does *not* auto-reconnect (couchpad learned this the hard way).
- **Session end** (close, error, replace, stop): `Injector.releaseAll()`, so no
  button is left held ([[117-nonfunctional-requirements|N6]]).

**Up:** [[000-graph]]

**Links:** [[115-threat-model]] · [[112-wire-protocol]] · [[307-certificate-lifecycle]] · [[306-concurrency-model]] · [[114-menu-bar-panel-contract]]
