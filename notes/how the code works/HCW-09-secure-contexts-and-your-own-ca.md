---
id: HCW-09
title: Secure contexts, TLS, and running your own CA
summary: Browsers hide WebCodecs from http pages, so couchview must serve HTTPS on a LAN; it mints a name-constrained root once, the iPhone trusts it once, and server certificates are re-issued freely.
tags: [hcw, security, tls]
gate: 7
status: approved
created: 2026-09-25
---

# Secure contexts, TLS, and running your own CA

**Why it's here.** Browsers expose powerful APIs only in a **secure context**:
HTTPS, or `localhost`. `VideoDecoder` is one of them. On
`http://192.168.1.20` it simply doesn't exist, and you get a black screen
([[207-secure-context-forces-https-on-the-lan]]).

**How TLS trust works, in four lines.** The server shows a certificate: "I am
X, here's my public key, signed by Y". The browser trusts it if Y is in its list
of **roots**, the name matches, and it hasn't expired. Public CAs won't sign
`nitins-macbook.local`. So we become Y ourselves, and add Y to the phone's list, once.

**What `LocalCA` makes** (swift-certificates, P-256):
- **Root**: 10 years; `CA:true, pathlen 0`; `keyCertSign`; and **name
  constraints**: `.local`, `localhost`, private IPv4 only. This is the safety
  catch. Even if the key leaked, iOS refuses anything it signs for a real
  website. The tests prove it with Apple's `security verify-cert`.
- **Server certificate**: 397 days (Apple's limit for TLS server certificates is
  398); SANs = `<name>.local`, `localhost`, and current private IPs. It's
  re-issued on Start when needed ([[307-certificate-lifecycle]]).

**Delivery.** The `.cer` goes over AirDrop and the fingerprint is shown on both
ends, so nobody on the Wi-Fi can swap it. On iOS, trusting a root takes two
steps: install the profile, *then* enable full trust.

**General principle.** TLS moves the question from "is this network safe?" to
"do I trust this signer?". When you run the signer yourself, limit what it can
sign.

**Up:** [[000-graph]]

**Links:** [[207-secure-context-forces-https-on-the-lan]] · [[209-why-a-local-ca-with-swift-certificates]] · [[307-certificate-lifecycle]] · [[115-threat-model]] · [[HCW-10-pairing-and-authentication]]
