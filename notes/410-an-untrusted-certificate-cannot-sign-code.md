---
id: 410
title: An untrusted certificate cannot sign code
summary: codesign refuses a self-signed identity (by name or hash) until it is trusted for code signing, and recording that trust needs the user's password once — so the stable identity is a one-time script Nitin runs.
tags: [build-log, macos, signing]
gate: 4
status: approved
created: 2026-09-25
---

# An untrusted certificate cannot sign code

The goal was a stable signature, so that macOS keeps the
[[211-two-macos-permissions|two permissions]] across rebuilds. I tried this in a
throwaway keychain:
- OpenSSL 3's default PKCS#12 won't import ("MAC verification failed"). macOS
  only reads the old format, so export with `-legacy`.
- Once imported, `security find-identity` lists it as
  `CSSMERR_TP_NOT_TRUSTED`, and `codesign` says "no identity found", **by name
  and by SHA-1 hash alike**.
- Trusting it for code signing (`security add-trusted-cert -p codeSign`) changes
  trust settings, and macOS rightly asks for the user's password.

So `scripts/make-signing-identity.sh` is run **once by Nitin**. It puts the
identity in its own keychain, with a random password stored at mode 0600, so
builds never prompt. `scripts/build.sh` uses it when present and falls back to
ad-hoc signing with a clear warning when not ([[601-couchview-as-a-mac-app]]).

**Up:** [[000-graph]]

**Links:** [[211-two-macos-permissions]] · [[601-couchview-as-a-mac-app]] · [[507-manual-test-checklist]]
