---
id: 214
title: Reuse couchpad's gesture recogniser
summary: couchpad's gestures.js is a pure, Node-tested function of touches — copy it in for trackpad mode rather than rewrite it.
tags: [stack, decision, input]
gate: 2
status: approved
created: 2026-09-25
---

# Reuse couchpad's gesture recogniser

Couchpad's `gestures.js` turns raw touches into move, click, double-click,
right-click, scroll and drag. It is a pure function: time is passed in and
never read, which is why Node could test it. That makes it portable. Couchview
copies it into its page for [[111-touch-modes|trackpad mode]], along with its
tests, and records the source commit.

It is **copied, not shared**. The projects have separate repos and a shared
package would be premature. If the copies drift, that's fine: couchview's
direct-touch mode will need different rules (a tap *means* "here").

**Up:** [[000-graph]]

**Links:** [[111-touch-modes]] · [[212-why-cgevent-from-swift]] · [[202-why-phone-web-page-not-native-app]] · [[500-test-strategy]]
