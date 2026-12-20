---
id: 601
title: couchview as a Mac app
summary: scripts/build.sh assembles couchview.app (binary + web/ in Resources, LSUIElement) and signs it with a stable self-made identity when one exists, so Screen Recording and Accessibility survive rebuilds; otherwise ad-hoc with a warning.
tags: [shipping, macos]
gate: 6
status: approved
created: 2026-09-25
---

# couchview as a Mac app

**Why a bundle at all:** macOS gives permissions to the *responsible app*. Run
from Terminal, Terminal holds Screen Recording and Accessibility for every
script it will ever run. As `couchview.app`, only couchview does
([[211-two-macos-permissions]]).

**What `scripts/build.sh` does:** `swift build -c release`, then a bundle with
the binary in `Contents/MacOS`, `web/` in `Contents/Resources/web` (where
`System.webDirectory` looks first), and an `Info.plist` with `LSUIElement`
(menu bar only, no Dock icon) and a Screen Recording usage string. Then it signs.

**Signing, and why it matters:** macOS records a grant against the app's
*designated requirement*. For an ad-hoc signature, that requirement is the
exact binary hash, so every rebuild is a stranger to macOS. With
`scripts/make-signing-identity.sh` run once, builds are signed by a stable
self-made certificate kept in its own keychain, and the grants stick
([[410-an-untrusted-certificate-cannot-sign-code]] explains why it needs your
password once). Without it, `build.sh` signs ad-hoc and says what to do.

**Not done:** notarisation (it needs a paid Apple developer account), an app
icon, and launch at login. All three are parked in [[inbox/app-polish]].

**Up:** [[000-graph]]

**Links:** [[211-two-macos-permissions]] · [[410-an-untrusted-certificate-cannot-sign-code]] · [[213-why-a-swiftui-menu-bar-app]] · [[600-github-upload-plan]] · [[inbox/app-polish]]
