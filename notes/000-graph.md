---
id: 000
title: Graph — the router
summary: Read this first. It says which notes to load for a given task. Never read notes/ wholesale.
tags: [meta, router]
status: living
created: 2026-09-25
---

# Graph — the router for couchview

**For Claude:** read `CLAUDE.md` (gate tracker), then this file, then find your
task under [Load sets](#load-sets) and read *only* the notes that row names.

**For Nitin:** this is the hub of the Obsidian graph. Every note links here and
is linked from here, so the local graph of this note shows the whole project.

**Maintenance:** any note that is added, renamed or superseded is updated here in the same turn.

---

## Load sets

| Task | Read these |
|---|---|
| Understand the project cold | [[HCW-00-the-whole-system-in-one-picture]] · [[001-charter]] · [[110-functional-requirements-v1]] · [[302-pipeline]] · [[300-module-layout]] |
| Learn it deeply (Nitin) | [[HCW-00-the-whole-system-in-one-picture]] → follow its reading order · end at [[HCW-99-what-i-can-now-explain-in-an-interview]] |
| Argue about scope | [[103-non-goals-v1]] · [[110-functional-requirements-v1]] · [[100-problem-watch-and-drive-from-the-couch]] · [[inbox/any-network-access]] |
| Change `Capture.swift` / `TestPattern.swift` | [[203-why-screencapturekit]] · [[302-pipeline]] · [[211-two-macos-permissions]] · [[504-capture-errors-were-swallowed]] |
| Change `Encoder.swift` / `AVC.swift` | [[204-why-videotoolbox-h264]] · [[305-backpressure-and-keyframes]] · [[403-a-still-screen-needs-a-refresh-frame]] · [[407-the-encoder-callback-can-reenter]] |
| Change `Mailbox.swift` / `Viewer.swift` / `Hub.swift` | [[305-backpressure-and-keyframes]] · [[306-concurrency-model]] · [[304-pairing-and-auth]] · [[406-a-websocket-stream-iterates-once]] |
| Change `Command.swift` / `Wire.swift` / `wire.js` | [[112-wire-protocol]] · [[301-data-model]] · [[502-deep-json-crashed-the-app-before-auth]] · [[117-nonfunctional-requirements]] |
| Change `Server.swift` or TLS | [[208-why-hummingbird-server]] · [[304-pairing-and-auth]] · [[307-certificate-lifecycle]] · [[404-pinned-websocket-versions]] |
| Change `CertificateAuthority.swift` | [[307-certificate-lifecycle]] · [[209-why-a-local-ca-with-swift-certificates]] · [[115-threat-model]] |
| Change `Injector.swift` / `Keys.swift` / `Geometry.swift` | [[212-why-cgevent-from-swift]] · [[111-touch-modes]] · [[112-wire-protocol]] · [[211-two-macos-permissions]] |
| Change `Controller.swift` / `main.swift` / add a flag | [[306-concurrency-model]] · [[113-launch-contract]] · [[405-exit-from-a-concurrency-thread-hung]] · [[504-capture-errors-were-swallowed]] |
| Change the menu-bar panel | [[114-menu-bar-panel-contract]] · [[213-why-a-swiftui-menu-bar-app]] · [[211-two-macos-permissions]] |
| Change the player (`player.js`, `clock.js`) | [[303-av-sync]] · [[305-backpressure-and-keyframes]] · [[205-why-webcodecs-not-webrtc-or-mse]] · [[402-ios-audio-session-and-silent-switch]] |
| Change touch (`touch.js`, `view.js`, `gestures.js`) | [[111-touch-modes]] · [[401-direct-touch-is-pure-too]] · [[214-reuse-couchpads-gesture-recogniser]] · [[501-the-first-picture-was-a-16x-close-up]] · [[503-nan-poisoned-the-view]] |
| Change the page shell (`app.js`, `index.html`) | [[116-phone-page-layout]] · [[304-pairing-and-auth]] · [[402-ios-audio-session-and-silent-switch]] |
| Set up a new Mac (`scripts/setup.sh`) | [[412-one-command-setup-on-a-new-mac]] · [[411-reaching-couchview-over-tailscale]] · [[211-two-macos-permissions]] |
| Use couchview away from home (`scripts/remote.sh`) | [[411-reaching-couchview-over-tailscale]] · [[307-certificate-lifecycle]] · [[305-backpressure-and-keyframes]] |
| Build or sign the app (`scripts/`) | [[601-couchview-as-a-mac-app]] · [[410-an-untrusted-certificate-cannot-sign-code]] · [[211-two-macos-permissions]] |
| Write or fix tests | [[500-test-strategy]] · [[408-testing-without-permissions]] · [[409-swift-testing-needs-the-framework-path]] · [[505-a-test-client-shared-a-connection-pool]] · plus the module's row |
| Test on a real iPhone | [[507-manual-test-checklist]] · [[307-certificate-lifecycle]] · [[402-ios-audio-session-and-silent-switch]] |
| Debug lag or stutter | [[303-av-sync]] · [[305-backpressure-and-keyframes]] · [[117-nonfunctional-requirements]] · [[302-pipeline]] |
| Debug a black screen | [[207-secure-context-forces-https-on-the-lan]] · [[211-two-macos-permissions]] · [[403-a-still-screen-needs-a-refresh-frame]] · [[501-the-first-picture-was-a-16x-close-up]] |
| Security review | [[115-threat-model]] · [[304-pairing-and-auth]] · [[307-certificate-lifecycle]] · [[502-deep-json-crashed-the-app-before-auth]] |
| Publish to GitHub | [[600-github-upload-plan]] · [[601-couchview-as-a-mac-app]] |

---

## Nodes

### Meta
- [[001-charter]] — The Mac's whole screen and sound streamed to an iPhone web page at movie quality, with touches driving the mouse.
- [[002-open-questions]] — All six Gate 2 questions resolved with their proposed defaults (Nitin approved all gates on 2026-09-25); one stays a manual check.

### Problem and requirements — what it must do
- [[100-problem-watch-and-drive-from-the-couch]] — A movie playing on the Mac can only be watched at the Mac; couchpad can drive it from the couch but you can't see what you're driving.
- [[103-non-goals-v1]] — No off-LAN access, no multiple viewers, no typing, no multi-display choice, no Android/desktop target, no native app, no audio codec.
- [[110-functional-requirements-v1]] — R1–R16 — start/stop, pair by QR, trust the CA, stream picture+sound, two touch modes, zoom, movie keys, reconnect, permissions visible.
- [[111-touch-modes]] — Direct mode treats the picture like a touch screen (tap there = click there); trackpad mode is couchpad; two fingers always zoom/pan the picture in direct mode.
- [[112-wire-protocol]] — One wss:// socket — binary media messages (config, video, audio) Mac→phone with a 1-byte type; JSON text messages both ways for hello, input and control.
- [[113-launch-contract]] — couchview (menu-bar app) or couchview --headless; flags --port, --test-pattern, --dev-http, --bitrate; exit 0 / 1 / 2.
- [[114-menu-bar-panel-contract]] — What the panel shows and does — state, Start/Stop, QR + URL, permissions with fix buttons, certificate send/reveal + fingerprint, quality, new code, quit.
- [[115-threat-model]] — Protects the screen from Wi-Fi eavesdroppers and control from Wi-Fi strangers and web pages; accepts that same-user Mac processes could read the CA key.
- [[116-phone-page-layout]] — The picture fills the screen; a floating ••• button opens a bar of movie keys, mode switch, Fit and stats; a first-tap overlay unlocks sound.
- [[117-nonfunctional-requirements]] — ~100 ms glass-to-glass on 5 GHz Wi-Fi, 60 fps, 1440p, 20 Mbps default, <15% CPU, no unbounded queues, nothing stays pressed, uncrashable by input.

### Stack — what it is built with
- [[200-tech-stack]] — A Swift menu-bar app on the Mac (ScreenCaptureKit, VideoToolbox, CGEvent, Hummingbird over TLS) streams to a plain HTML/JS page on the iPhone (WebCodecs, Web Audio).
- [[201-why-swift-on-the-mac-not-python]] — Couchpad picked Python because it only posted a few events; here the core is a 60 fps media pipeline in Apple frameworks that Swift calls natively.
- [[202-why-phone-web-page-not-native-app]] — Nitin's call — no Xcode, no signing, no 7-day reinstall; Safari's WebCodecs gives hardware decoding, which is the only thing a native app was needed for.
- [[203-why-screencapturekit]] — The only current macOS capture API — GPU frames, only-when-changed delivery, cursor control, and system audio in the same stream.
- [[204-why-videotoolbox-h264]] — The M4's hardware encoder does 1440p60 at almost no CPU; H.264 because bandwidth is free on a LAN and every Safari decodes it.
- [[205-why-webcodecs-not-webrtc-or-mse]] — WebRTC needs a huge stack on the Mac; MSE buffers too much for touch control; WebCodecs takes our already-encoded frames straight to the hardware decoder.
- [[206-why-websocket-for-the-stream]] — Safari can only open TCP-based sockets to a plain server; on a LAN TCP is fine as long as the Mac drops frames instead of queueing them.
- [[207-secure-context-forces-https-on-the-lan]] — WebCodecs and AudioWorklet only exist on HTTPS pages, so plain http://192.168.x.x would show a blank screen — v1 needs TLS with a certificate the iPhone trusts.
- [[208-why-hummingbird-server]] — One port serving the page, the WebSocket and TLS, in async/await Swift — the role aiohttp played in couchpad.
- [[209-why-a-local-ca-with-swift-certificates]] — couchview mints its own name-constrained root once, the iPhone trusts it once, and the Mac re-issues its server certificate freely — no mkcert, no openssl flags.
- [[210-why-raw-pcm-audio-in-v1]] — 48 kHz stereo PCM is 1.5 Mbps — noise next to the video on a LAN — and skipping the audio codec means no encoder, no Safari 26 floor, and one less thing to debug.
- [[211-two-macos-permissions]] — Screen Recording to see, Accessibility to click; both attach to the responsible app, so couchview is a signed .app from day one, with a stable signature so grants survive rebuilds.
- [[212-why-cgevent-from-swift]] — The same Quartz call couchpad made through pyobjc, now native — plus absolute positioning, which couchpad never needed.
- [[213-why-a-swiftui-menu-bar-app]] — A menu-bar icon with Start/Stop, the QR code and permission status — native SwiftUI, no web view, since the Mac side is already Swift.
- [[214-reuse-couchpads-gesture-recogniser]] — couchpad's gestures.js is a pure, Node-tested function of touches — copy it in for trackpad mode rather than rewrite it.

### Architecture — how it is built
- [[300-module-layout]] — A pure CouchviewCore library (protocol, wire, mailbox, geometry, token, certificates) under a thin couchview executable that owns every Apple media/UI/event API; the page is plain JS modules.
- [[301-data-model]] — Command (closed enum of inputs), MediaMessage (config/video/audio), Mailbox state, AppState, and the on-disk files in Application Support.
- [[302-pipeline]] — SCK frame → VT encode (AVCC) → Wire.pack → Mailbox → wss → wire.js → VideoDecoder → playout clock → canvas; touch → recogniser → JSON → Command.parse → Injector → CGEventPost.
- [[303-av-sync]] — Every item carries the Mac's host-clock pts; the phone learns the offset from the fastest arrivals, adds an adaptive delay, and schedules both sound and picture on that one clock.
- [[304-pairing-and-auth]] — A persistent 128-bit token in the URL fragment, sent as the first message, checked in constant time; one viewer, newest wins; release-all on every session end.
- [[305-backpressure-and-keyframes]] — When the socket can't keep up, drop queued video and resume at a fresh keyframe; the phone does the same when its decoder falls behind; a new viewer gets a keyframe of the last frame.
- [[306-concurrency-model]] — Main actor for UI; a Controller actor serialises start/stop; capture and encoder callbacks run on their own queues and push synchronously into a locked Mailbox; one sender task and one reader task per viewer.
- [[307-certificate-lifecycle]] — CA made once (10 y, P-256, name-constrained); server cert re-issued on Start whenever it expires within 30 days or doesn't cover the current name and private IPs; only private IPs are ever put in it.

### Build log — what reality taught us
- [[401-direct-touch-is-pure-too]] — touch.js owns no timer; the page calls tick(now) every frame, so a 450 ms hold is testable with exact timestamps in Node, like couchpad's gestures.js.
- [[402-ios-audio-session-and-silent-switch]] — Web Audio on iPhone is muted by the silent switch unless navigator.audioSession.type = "playback", can only start inside a tap, and the phone locks mid-film unless a Wake Lock is held.
- [[403-a-still-screen-needs-a-refresh-frame]] — ScreenCaptureKit sends nothing while nothing changes, so a phone joining a paused film would see black; the encoder keeps the last picture and re-encodes it as a keyframe on request.
- [[404-pinned-websocket-versions]] — swift-websocket 1.6 uses Span.bytes, which the Command Line Tools' Swift 6.2 marks macOS-26-only, so hummingbird-websocket is pinned to 2.6.x and swift-websocket to < 1.6.
- [[405-exit-from-a-concurrency-thread-hung]] — --headless called exit(2) from a Swift Task while the main thread sat in dispatchMain(); the process hung. Exiting via DispatchQueue.main fixed it.
- [[406-a-websocket-stream-iterates-once]] — The first viewer loop read the hello in a child task and then made a second iterator — which silently yields nothing; the fix is one iterator plus a timer that closes the socket if no hello comes.
- [[407-the-encoder-callback-can-reenter]] — VideoToolbox may call the output handler inside EncodeFrame, and that path can end in requestKeyFrame() on the same thread — a plain lock would deadlock, so Encoder uses NSRecursiveLock.
- [[408-testing-without-permissions]] — Three switches make the real app testable end to end with no grants and no iPhone — --test-pattern for the screen, COUCHVIEW_RECORD_INPUT=1 for the mouse, --dev-http for the certificate — driven by a headless Chromium.
- [[409-swift-testing-needs-the-framework-path]] — With only the Command Line Tools, `swift test` can't find the Testing module; scripts/test.sh passes -F/-rpath to the CLT's Frameworks folder.
- [[410-an-untrusted-certificate-cannot-sign-code]] — codesign refuses a self-signed identity (by name or hash) until it is trusted for code signing, and recording that trust needs the user's password once — so the stable identity is a one-time script Nitin runs.
- [[411-reaching-couchview-over-tailscale]] — Away from home: couchview on loopback, `tailscale serve` in front with a real ts.net certificate; no open port, no CA on the phone; phone-side network is the bitrate limit.
- [[412-one-command-setup-on-a-new-mac]] — New Mac = clone + scripts/setup.sh; it does every machine step and lists the ones macOS/Tailscale reserve for a person.

### Testing — what broke and why
- [[500-test-strategy]] — 476 cases in four layers — Swift core (202), page JS (184), protocol/network attacks on the real server (76), real-browser end to end (14) — plus ~57,000 seeded fuzz operations; macOS and the iPhone are stood in for, then checked by hand.
- [[501-the-first-picture-was-a-16x-close-up]] — view.js derived zoom from k ÷ fitScale, and its initial k had never been fitted, so the first real picture inherited a zoom of 16; zoom is now stored state. Class — derived state computed from an uninitialised base.
- [[502-deep-json-crashed-the-app-before-auth]] — A 3.6 KB message of 600 nested objects overflowed JSONSerialization's recursion and killed couchview; because the hello is parsed too, anyone on the Wi-Fi could do it. A linear depth pre-scan (max 8) now runs first. Class — recursive parser on untrusted input.
- [[503-nan-poisoned-the-view]] — view.resize guarded sizes with Math.max(1, x), but Math.max(1, NaN) is NaN, so one bad size made every later coordinate NaN. Class — guards that NaN slips through.
- [[504-capture-errors-were-swallowed]] — ScreenCapture had an onError hook that nothing set, so if macOS stopped the capture the phone would show a frozen picture forever; the Controller now stops cleanly and the panel says why. Class — an error path with no listener.
- [[505-a-test-client-shared-a-connection-pool]] — The protocol suite's first WebSocket after its HTTP probes died in 3 ms — not the server: Node's fetch and WebSocket share undici's keep-alive pool. HTTP probes now use node:http with no agent. Class — hidden shared state in test tooling.
- [[507-manual-test-checklist]] — What no automated test here can check — Safari on iOS, the certificate install, sound and the silent switch, sleep, lip sync by eye, touch feel, permissions in the .app, and whether capture survives a muted Mac.
- [[508-a-restart-was-refused-the-port]] — TIME_WAIT from the last viewer made a quick restart fail to bind; SO_REUSEADDR fixes it and still refuses a second live copy.

### Shipping — getting it off the workbench
- [[600-github-upload-plan]] — The exact commands, in order, to put couchview on GitHub from nothing — git identity, init, a check that no key file is staged, the first commit, gh repo create, push — with what each does and what to expect.
- [[601-couchview-as-a-mac-app]] — scripts/build.sh assembles couchview.app (binary + web/ in Resources, LSUIElement) and signs it with a stable self-made identity when one exists, so Screen Recording and Accessibility survive rebuilds; otherwise ad-hoc with a warning.

### How the code works — Gate 7, rebuild it from scratch
- [[HCW-00-the-whole-system-in-one-picture]] — Reading order for the teach-back notes, and the one diagram to redraw from memory before rebuilding couchview.
- [[HCW-01-capturing-the-screen]] — ScreenCaptureKit hands over GPU frames only when pixels change, plus system audio, all stamped on the Mac's host clock.
- [[HCW-02-video-compression-and-keyframes]] — H.264 sends a full picture (keyframe) now and then and only differences in between; that one fact explains the settings, the drop policy and the refresh frame.
- [[HCW-03-avcc-and-the-avcc-record]] — VideoToolbox emits length-prefixed NAL units plus an avcC record holding SPS/PPS; WebCodecs accepts exactly that, so frames cross the wire untouched.
- [[HCW-04-a-binary-protocol-by-hand]] — Media goes as binary WebSocket messages with a 1-byte type and fixed little-endian headers; control goes as JSON text; golden bytes shared by both test suites keep the two ends honest.
- [[HCW-05-backpressure-drop-to-a-keyframe]] — When the network can't keep up, a live stream must shed data, not queue it; the Mailbox drops all queued video past 6 frames and restarts at a fresh keyframe, so latency stays bounded.
- [[HCW-06-the-playout-clock]] — The phone can't read the Mac's clock, so it learns the offset from the fastest arrivals, adds an adaptive jitter delay, and plays sound and picture at pts + offset + delay — lip sync for free.
- [[HCW-07-decoding-and-drawing-frames]] — WebCodecs' VideoDecoder turns chunks into GPU VideoFrames; a requestAnimationFrame loop draws the newest due frame onto a canvas and closes every frame it doesn't draw.
- [[HCW-08-scheduling-sound-on-the-web]] — Each PCM chunk becomes an AudioBuffer started at an exact AudioContext time; chunks close together are butted end to end; and iOS adds three rules — a tap to start, the silent switch, and sleep.
- [[HCW-09-secure-contexts-and-your-own-ca]] — Browsers hide WebCodecs from http pages, so couchview must serve HTTPS on a LAN; it mints a name-constrained root once, the iPhone trusts it once, and server certificates are re-issued freely.
- [[HCW-10-pairing-and-authentication]] — TLS proves the Mac to the phone; a 128-bit token in the URL fragment proves the phone to the Mac — checked in constant time, first message only, one viewer, release-all on every exit.
- [[HCW-11-injecting-input-with-cgevent]] — Fractions from the phone become display points, then real Quartz mouse, scroll, key and media events posted into the HID stream — with the event-type rules macOS silently enforces.
- [[HCW-12-touch-as-pure-functions]] — touch.js, gestures.js and view.js take events and times in and give intentions out — no DOM, no clock, no network — so every rule is tested with exact timestamps in Node.
- [[HCW-13-concurrency-without-surprises]] — Actors where order of operations matters (start/stop), a lock where order of *items* matters (the mailbox), and three traps met for real — re-entrant callbacks, single-use streams, exit() off the main thread.
- [[HCW-14-macos-permissions-and-code-signing]] — TCC grants Screen Recording and Accessibility to the responsible app, remembered by code signature; so couchview ships as a bundle signed by a stable self-made identity that you trust once.
- [[HCW-15-testing-what-needs-permissions]] — Replace only the boundaries — screen, mouse, certificate, phone — with stand-ins, run everything between them for real, and attack the real server; that found four bugs no unit test would.
- [[HCW-99-what-i-can-now-explain-in-an-interview]] — Twelve questions an interviewer could ask about couchview, each with the answer in two or three sentences and the note that backs it.

### Inbox — parked ideas, not in scope
- [[inbox/any-network-access]] — Reaching the Mac from outside the home Wi-Fi needs NAT traversal and real authentication; parked for after v1.
- [[inbox/app-polish]] — A real icon, SMAppService launch-at-login, and notarisation for sharing the .app with others; none needed for Nitin's own use.
- [[inbox/typing]] — A keyboard in couchview's page, reusing couchpad's text path; parked because v1 is about watching.
---

## Not written yet

Nothing: every link in the vault resolves (checked 2026-09-25, end of Gate 7).
New ideas go to `inbox/` as their own notes.
