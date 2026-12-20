---
id: 208
title: Why Hummingbird for the server
summary: One port serving the page, the WebSocket and TLS, in async/await Swift — the role aiohttp played in couchpad.
tags: [stack, decision, network]
gate: 2
status: approved
created: 2026-09-25
---

# Why Hummingbird for the server

The Mac has to serve a few static files and one WebSocket, both over
[[207-secure-context-forces-https-on-the-lan|TLS]]. Hummingbird 2 does all of
that on one port. It is built on SwiftNIO (Apple's networking engine), written
for async/await, and maintained by the Swift Server Work Group. Its TLS uses
swift-nio-ssl, which loads PEM files, and our
[[209-why-a-local-ca-with-swift-certificates|local CA]] writes exactly that.

Alternatives considered:
- **Apple's Network.framework** has no dependencies, and TLS and WebSocket are
  built in. But its WebSocket listener only accepts upgrade requests, so
  serving the page would need a second port and an HTTP parser we'd write by
  hand. A hand-written parser on a port that can control the Mac is a security
  risk we don't need to take.
- **Vapor** would do the job, but it's a full web framework (routing, ORM,
  templating) for an app with one route.

**Up:** [[000-graph]]

**Links:** [[200-tech-stack]] · [[206-why-websocket-for-the-stream]] · [[207-secure-context-forces-https-on-the-lan]] · [[209-why-a-local-ca-with-swift-certificates]] · [[302-pipeline]]
