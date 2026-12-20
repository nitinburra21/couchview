---
id: 115
title: Threat model
summary: Protects the screen from Wi-Fi eavesdroppers and control from Wi-Fi strangers and web pages; accepts that same-user Mac processes could read the CA key.
tags: [requirements, security]
gate: 3
status: approved
created: 2026-09-25
---

# Threat model

**What's at stake:**
1. The picture: whatever is on screen, including passwords and messages.
2. Control of the Mac: [[211-two-macos-permissions|Accessibility]] means "do
   anything the user can".
3. The CA key: whoever holds it can impersonate `.local` names to the iPhone.

| Attacker | Defence |
|---|---|
| Someone on the same Wi-Fi sniffing | TLS on every byte ([[207-secure-context-forces-https-on-the-lan]]) |
| Someone on the Wi-Fi connecting | 128-bit token, constant-time check, one viewer ([[304-pairing-and-auth]]) |
| A malicious website open on the phone | doesn't know the token; the Mac runs nothing the phone names ([[112-wire-protocol]]) |
| A swapped certificate during setup | AirDrop delivery + fingerprint shown on both ends ([[307-certificate-lifecycle]]) |
| A stolen CA key used against the phone | name constraints: `.local` + private IPs only, so it can't pose as a bank ([[209-why-a-local-ca-with-swift-certificates]]) |

**Accepted:** another program running as Nitin on the Mac could read the key
files (mode 0600). It could also already read his screen and files, so this is
not a new hole. **Not defended in v1:** a stolen phone that has the URL, which
is what "New pairing code" is for.

**Up:** [[000-graph]]

**Links:** [[304-pairing-and-auth]] · [[307-certificate-lifecycle]] · [[209-why-a-local-ca-with-swift-certificates]] · [[211-two-macos-permissions]] · [[112-wire-protocol]]
