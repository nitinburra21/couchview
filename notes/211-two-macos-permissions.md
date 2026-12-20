---
id: 211
title: Two macOS permissions, owned by a real app
summary: Screen Recording to see, Accessibility to click; both attach to the responsible app, so couchview is a signed .app from day one, with a stable signature so grants survive rebuilds.
tags: [stack, macos, permissions]
gate: 2
status: approved
created: 2026-09-25
---

# Two macOS permissions, owned by a real app

Couchview needs **Screen Recording** to capture the screen and **Accessibility**
to post clicks. Couchpad only needed the second. As with couchpad, missing
permissions fail silently: capture returns black or nothing, and posted
events vanish. So both are checked up front and shown in the window.

macOS gives each permission to the *responsible app*. Run the binary from
Terminal, and Terminal would get both grants, which would pass them on to every
script you ever run there. So couchview is a real `.app` from Gate 4, following
couchpad's app note "couchpad-as-a-mac-app".

**A trap:** macOS remembers a grant by the app's code signature. An ad-hoc
signature changes on every rebuild, so each rebuild would silently lose both
grants. Signing with a stable self-made code-signing certificate avoids that
([[601-couchview-as-a-mac-app]]). Recent macOS versions may also re-ask for
Screen Recording periodically. That comes from the operating system, not from a bug.

**Up:** [[000-graph]]

**Links:** [[203-why-screencapturekit]] · [[212-why-cgevent-from-swift]] · [[201-why-swift-on-the-mac-not-python]] · [[601-couchview-as-a-mac-app]] · [[115-threat-model]]
