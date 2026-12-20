---
id: 409
title: swift-testing needs the framework path without Xcode
summary: With only the Command Line Tools, `swift test` can't find the Testing module; scripts/test.sh passes -F/-rpath to the CLT's Frameworks folder.
tags: [build-log, testing, tooling]
gate: 4
status: approved
created: 2026-09-25
---

# swift-testing needs the framework path without Xcode

`import Testing` failed with "no such module". The framework *is* installed,
at `/Library/Developer/CommandLineTools/Library/Developer/Frameworks/Testing.framework`.
But SwiftPM only searches there automatically when full Xcode is installed.

`scripts/test.sh` adds the path for the compiler (`-Xswiftc -F`), the linker
(`-Xlinker -F`) and at run time (`-Xlinker -rpath`). That third one matters: a
binary that links but can't find the framework when it launches fails with a
confusing `dyld` error, not a test failure.

This is the cost of [[202-why-phone-web-page-not-native-app|not installing Xcode]].
It's one script, written once.

**Up:** [[000-graph]]

**Links:** [[500-test-strategy]] · [[404-pinned-websocket-versions]] · [[202-why-phone-web-page-not-native-app]]
