---
id: 209
title: Why a local CA, made with swift-certificates
summary: couchview mints its own name-constrained root once, the iPhone trusts it once, and the Mac re-issues its server certificate freely — no mkcert, no openssl flags.
tags: [stack, decision, security]
gate: 2
status: approved
created: 2026-09-25
---

# Why a local CA, made with swift-certificates

The iPhone needs to trust the Mac's HTTPS certificate
([[207-secure-context-forces-https-on-the-lan]]). On first launch, couchview
creates a small root certificate authority (CA). It then issues a server
certificate for `Nitins-MacBook-Air-2.local` (the Bonjour name, which survives
IP changes) plus the current LAN IP. The iPhone installs the root **once**:
Settings → Profile Downloaded → Install, then About → Certificate Trust Settings
→ turn it on. That is an honest, one-time bit of friction.

**Risk:** a CA your phone trusts can vouch for *any* website, including a fake
bank. So the root is **name-constrained** to `.local` and private IP ranges,
which iOS enforces. Its private key is a 0600 file (Gate 3 dropped the Keychain, see
[[307-certificate-lifecycle]]), and the root is delivered
over AirDrop rather than a plain-HTTP download that someone else on the Wi-Fi
could swap ([[304-pairing-and-auth]]).

**Why swift-certificates:** Apple's pure-Swift X.509 library builds the root
and the server certificate in code, so there's nothing to shell out to. `mkcert`
would be an extra install and doesn't do name constraints by default. The
system `openssl` is LibreSSL, and its flags differ from the tutorials.

**Up:** [[000-graph]]

**Links:** [[207-secure-context-forces-https-on-the-lan]] · [[208-why-hummingbird-server]] · [[304-pairing-and-auth]] · [[002-open-questions]] · [[115-threat-model]]
