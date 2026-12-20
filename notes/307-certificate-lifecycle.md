---
id: 307
title: Certificate lifecycle
summary: CA made once (10 y, P-256, name-constrained); server cert re-issued on Start whenever it expires within 30 days or doesn't cover the current name and private IPs; only private IPs are ever put in it.
tags: [architecture, security]
gate: 3
status: approved
created: 2026-09-25
---

# Certificate lifecycle

- **CA**: made on the first Start. P-256, valid 10 years. `basicConstraints
  CA, pathlen 0`, `keyUsage keyCertSign`, and **name constraints**: DNS
  `local`, IPs `10/8`, `172.16/12`, `192.168/16`. It's sent to the phone once
  via AirDrop, and its SHA-256 fingerprint is shown in the panel ([[114-menu-bar-panel-contract]]).
- **Server certificate**: P-256, valid **397 days** (Apple's limit for TLS
  server certs is 398). SANs: `<LocalHostName>.local`, `localhost`, and the
  Mac's current private IPv4 addresses. It is re-issued on Start if it expires
  within 30 days or its SANs don't cover the current name and IPs. Re-issuing
  is free, and the phone doesn't notice, because it trusts the CA, not the leaf.
- **Only private IPs go in the SAN.** A public or `100.64/10` address falls
  outside the name constraints, and Apple rejects the *whole* certificate if
  any one name breaks them. Verified with `security verify-cert` on 2026-09-25:
  `.local` passes, `www.example.com` is refused.
- **Key storage**: PEM files, mode 0600. The Keychain was considered, but an
  app whose ad-hoc signature changes on every rebuild triggers Keychain access
  prompts ([[209-why-a-local-ca-with-swift-certificates]] · [[115-threat-model]]).

**Up:** [[000-graph]]

**Links:** [[209-why-a-local-ca-with-swift-certificates]] · [[115-threat-model]] · [[304-pairing-and-auth]] · [[114-menu-bar-panel-contract]] · [[207-secure-context-forces-https-on-the-lan]]
