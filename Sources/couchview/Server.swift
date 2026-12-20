// One port: the page, the socket, and TLS. Why Hummingbird: notes/208-why-hummingbird-server.md

import CouchviewCore
import Foundation
import Hummingbird
import HummingbirdCore
import HummingbirdTLS
import HummingbirdWebSocket
import Logging
import NIOCore

enum ServerError: Error, CustomStringConvertible {
    case bind(String), web(String)
    var description: String {
        switch self {
        case .bind(let m): "could not open the port: \(m)"
        case .web(let m): "web files missing: \(m)"
        }
    }
}

/// The page's files, read once at start. Only these names are ever served.
struct WebFiles: Sendable {
    static let types: [String: String] = [
        "html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8",
        "css": "text/css; charset=utf-8", "png": "image/png", "svg": "image/svg+xml",
    ]
    let files: [String: (type: String, body: [UInt8])]

    init(directory: URL) throws {
        var files: [String: (String, [UInt8])] = [:]
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        for name in names {
            let ext = (name as NSString).pathExtension
            guard let type = Self.types[ext], !name.hasPrefix(".") else { continue }
            let data = try Data(contentsOf: directory.appendingPathComponent(name))
            files[name] = (type, [UInt8](data))
        }
        guard files["index.html"] != nil else { throw ServerError.web(directory.path) }
        self.files = files
    }

    func response(_ name: String) -> Response {
        guard let f = files[name] else { return Response(status: .notFound) }
        var headers = HTTPFields()
        headers[.contentType] = f.type
        // The phone must never run yesterday's page against today's Mac.
        headers[.cacheControl] = "no-store"
        headers[.init("X-Content-Type-Options")!] = "nosniff"
        headers[.init("Referrer-Policy")!] = "no-referrer"
        return Response(status: .ok, headers: headers, body: .init(byteBuffer: ByteBuffer(bytes: f.body)))
    }
}

/// Hummingbird's basic WebSocket context plus the peer's address, for the panel.
struct CouchviewContext: RequestContext, WebSocketRequestContext {
    var coreContext: CoreRequestContextStorage
    let webSocket: WebSocketHandlerReference<CouchviewContext>
    let remoteAddress: SocketAddress?

    init(source: ApplicationRequestContextSource) {
        coreContext = .init(source: source)
        webSocket = .init()
        remoteAddress = source.channel.remoteAddress
    }
}

final class Server: @unchecked Sendable {
    private var task: Task<Void, Error>?

    /// Starts listening; returns once the port is bound (or throws if it couldn't be).
    func start(
        port: Int, devHTTP: Bool, certificatePEM: String?, keyPEM: String?,
        web: WebFiles, session: ViewerSession
    ) async throws {
        let router = Router(context: CouchviewContext.self)
        router.get("/") { _, _ in web.response("index.html") }
        router.get("/:name") { _, context in
            web.response(context.parameters.get("name") ?? "")
        }
        router.ws("/ws") { inbound, outbound, context in
            let peer = context.requestContext.remoteAddress?.ipAddress ?? "?"
            await session.run(inbound: inbound, outbound: outbound, peer: peer)
        }

        let ws = HTTPServerBuilder.http1WebSocketUpgrade(
            webSocketRouter: router,
            configuration: .init(maxFrameSize: Command.maxBytes, autoPing: .enabled(timePeriod: .seconds(5)))
        )
        let server: HTTPServerBuilder
        let host: String
        if devHTTP {
            // Loopback only: a desktop browser counts localhost as a secure context.
            server = ws
            host = "127.0.0.1"
        } else {
            guard let certificatePEM, let keyPEM else { throw ServerError.bind("no certificate") }
            let chain = try NIOSSLCertificate.fromPEMBytes(Array(certificatePEM.utf8))
            let key = try NIOSSLPrivateKey(bytes: Array(keyPEM.utf8), format: .pem)
            var tls = TLSConfiguration.makeServerConfiguration(certificateChain: chain.map { .certificate($0) },
                                                              privateKey: .privateKey(key))
            tls.minimumTLSVersion = .tlsv12
            server = try .tls(ws, tlsConfiguration: tls)
            host = "0.0.0.0"
        }

        var logger = Logger(label: "couchview")
        logger.logLevel = ProcessInfo.processInfo.environment["COUCHVIEW_DEBUG"] == nil ? .warning : .debug

        let bound = AsyncStream<Void>.makeStream()
        let app = Application(
            router: router,
            server: server,
            configuration: .init(address: .hostname(host, port: port), serverName: nil, reuseAddress: false),
            onServerRunning: { _ in bound.continuation.yield(); bound.continuation.finish() },
            logger: logger
        )
        let task = Task {
            defer { bound.continuation.finish() }
            try await app.runService(gracefulShutdownSignals: [])
        }
        self.task = task
        var it = bound.stream.makeAsyncIterator()
        if await it.next() == nil {
            // The service ended before it was running: that's a bind failure.
            let error: Error
            switch await task.result {
            case .failure(let e): error = e
            case .success: error = ServerError.bind("stopped during start")
            }
            self.task = nil
            throw ServerError.bind(String(describing: error))
        }
    }

    func stop() async {
        task?.cancel()
        _ = await task?.result
        task = nil
    }
}
