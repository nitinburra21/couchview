// One connected phone: prove the token, then run two loops side by side — a sender
// draining the mailbox into the socket, and a reader turning messages into input.
// notes/304-pairing-and-auth.md · notes/306-concurrency-model.md

import CouchviewCore
import Foundation
import HummingbirdWebSocket
import NIOCore

final class Viewer: @unchecked Sendable {
    let mailbox = Mailbox()
    let id = UUID()
    let peer: String
    init(peer: String) { self.peer = peer }

    /// Tell this viewer why it is being dropped, then close.
    func kick(_ reason: String) {
        mailbox.push(.bye(reason))
    }
}

struct ViewerSession {
    let hub: Hub
    let injector: InputSink
    let token: @Sendable () -> String
    let onChange: @Sendable () -> Void
    static let helloTimeout: Duration = .seconds(5)

    func run(inbound: WebSocketInboundStream, outbound: WebSocketOutboundWriter, peer: String) async {
        // A WebSocket stream can be iterated only once, so one iterator serves the
        // hello and then the input loop.
        var messages = inbound.messages(maxSize: Command.maxBytes).makeAsyncIterator()

        // 1. Hello first, within 5 s — else the socket is closed under us, which
        //    ends `next()`. No media goes out before a good hello.
        let timeout = Task {
            try await Task.sleep(for: Self.helloTimeout)
            try? await outbound.close(.policyViolation, reason: "no hello")
        }
        let first = try? await messages.next()
        timeout.cancel()
        guard case .text(let text)? = first,
              case .hello(let offered)? = Command.parse(text),
              Token.equal(offered, token())
        else {
            try? await outbound.write(.text(#"{"t":"bye","reason":"bad-token"}"#))
            try? await outbound.close(.policyViolation, reason: "bad token")
            return
        }

        let viewer = Viewer(peer: peer)
        if let old = hub.attach(viewer) { old.kick("replaced") }
        onChange()
        viewer.mailbox.push(.text(Self.welcome(hub: hub)))

        // 2. The sender drains the mailbox in its own task; this task reads input.
        //    When the sender says bye and closes, the peer's close ends the reader;
        //    when the reader ends, finishing the mailbox ends the sender.
        let sender = Task { await Self.send(viewer.mailbox, to: outbound) }
        while let message = try? await messages.next() {
            guard case .text(let s) = message, let command = Command.parse(s) else { continue }
            switch command {
            case .hello: continue
            case .keyFrame: hub.encoder?.requestKeyFrame()
            default: injector.apply(command)
            }
        }
        viewer.mailbox.finish()
        await sender.value

        // 3. Whatever happened, nothing stays pressed.
        injector.releaseAll()
        hub.detach(viewer)
        onChange()
    }

    static func send(_ mailbox: Mailbox, to outbound: WebSocketOutboundWriter) async {
        do {
            while let item = await mailbox.next() {
                switch item {
                case .text(let s):
                    try await outbound.write(.text(s))
                case .config(let b), .video(let b, _), .audio(let b, _):
                    try await outbound.write(.binary(ByteBuffer(bytes: b)))
                case .bye(let reason):
                    try await outbound.write(.text(#"{"t":"bye","reason":"\#(reason)"}"#))
                    try await outbound.close(.normalClosure, reason: reason)
                    return
                }
            }
        } catch {
            // Socket gone; the reader loop will end too.
        }
    }

    static func welcome(hub: Hub) -> String {
        let w = hub.encoder?.width ?? 0, h = hub.encoder?.height ?? 0
        let name = Host.current().localizedName ?? "Mac"
        let obj: [String: Any] = ["t": "welcome", "w": w, "h": h, "name": name]
        let data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data("{}".utf8)
        return String(decoding: data, as: UTF8.self)
    }
}
