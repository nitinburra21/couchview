---
id: HCW-10
title: Pairing and authentication
summary: TLS proves the Mac to the phone; a 128-bit token in the URL fragment proves the phone to the Mac — checked in constant time, first message only, one viewer, release-all on every exit.
tags: [hcw, security]
gate: 7
status: approved
created: 2026-09-25
---

# Pairing and authentication

**The two directions.** TLS answers "is this really my Mac?"
([[HCW-09-secure-contexts-and-your-own-ca]]). The **token** answers "is this
really my phone?" ([[304-pairing-and-auth]]).

**The token's journey:**
- 16 random bytes, base64url, saved at mode 0600, and the same across restarts
  so the Home Screen bookmark keeps working.
- It rides in the QR code's URL **after the `#`**. Browsers never send the fragment
  in requests, so it's not in any server log or `Referer` header.
- The page sends `{"t":"hello","token":…}` as its **first** WebSocket message.
  If no hello arrives in 5 s, or it's wrong, the socket gets `bye bad-token` and
  is closed. No byte of the screen is sent before this check.
- It's compared in **constant time**: all bytes are XORed together, then checked
  once. An early-exit comparison answers wrong guesses faster the more they get
  right, which lets an attacker find the token byte by byte from the timing.

**Session rules.** One viewer. A newer good hello wins, and the old one gets
`bye replaced` and does *not* auto-reconnect, or the two phones would take it in
turns forever (couchpad's lesson). Every session end calls `releaseAll()`, so a
dropped Wi-Fi mid-drag can't leave the mouse button held down.

**The hole found in testing.** The hello is *parsed* before it's checked, so the
parser is reachable by anyone on the Wi-Fi. That's how
[[502-deep-json-crashed-the-app-before-auth]] was a real denial of service.

**General principle.** Authenticate first, but remember the authenticator is
itself attack surface. Keep everything before it tiny and bounded.

**Up:** [[000-graph]]

**Links:** [[304-pairing-and-auth]] · [[115-threat-model]] · [[502-deep-json-crashed-the-app-before-auth]] · [[HCW-09-secure-contexts-and-your-own-ca]] · [[HCW-11-injecting-input-with-cgevent]]
