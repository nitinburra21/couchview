---
id: HCW-14
title: macOS permissions and code signing
summary: TCC grants Screen Recording and Accessibility to the responsible app, remembered by code signature; so couchview ships as a bundle signed by a stable self-made identity that you trust once.
tags: [hcw, macos, security]
gate: 7
status: approved
created: 2026-09-25
---

# macOS permissions and code signing

**What TCC is.** Transparency, Consent and Control, the part of macOS behind
Privacy & Security. Couchview needs **Screen Recording** (see) and
**Accessibility** (click). Both fail *silently* when missing, so the panel
checks them up front (`CGPreflightScreenCaptureAccess`, `AXIsProcessTrusted`)
([[211-two-macos-permissions]]).

**Who gets the grant?** The **responsible app**: whatever the user launched.
Run the binary from Terminal and Terminal gets it, for every script forever
after. Hence a real `couchview.app` ([[601-couchview-as-a-mac-app]]).

**How macOS recognises the app next time.** By its code signature's
*designated requirement*. That's a rule like "identifier com.nitinburra.couchview,
signed by certificate X". An **ad-hoc** signature's rule is the binary's exact
hash, so each rebuild is a new app and the grants silently vanish.

**The fix and its catch** ([[410-an-untrusted-certificate-cannot-sign-code]]): a
self-made code-signing certificate, in its own keychain with a random password
so builds never prompt. But `codesign` refuses an **untrusted** identity, and
recording trust takes the user's password once. So `make-signing-identity.sh`
is a one-time step Nitin runs. Also: OpenSSL 3's PKCS#12 won't import into
macOS without `-legacy`.

**General principle.** Permissions attach to an *identity*. Make the identity
stable before asking users to grant anything to it.

**Up:** [[000-graph]]

**Links:** [[211-two-macos-permissions]] · [[601-couchview-as-a-mac-app]] · [[410-an-untrusted-certificate-cannot-sign-code]] · [[504-capture-errors-were-swallowed]] · [[HCW-11-injecting-input-with-cgevent]]
