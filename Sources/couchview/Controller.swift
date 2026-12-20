// Start and stop, one at a time. notes/306-concurrency-model.md
// Start order puts the port last among the things that can fail, so a failed start
// never leaves a port open (couchpad's bug 505); stop runs in reverse.

import CouchviewCore
import Foundation

/// Read from the viewer loop on every hello, written by "New pairing code".
final class TokenBox: @unchecked Sendable {
    private let lock = NSLock()
    private var value: String
    init(_ v: String) { value = v }
    var current: String {
        get { lock.lock(); defer { lock.unlock() }; return value }
        set { lock.lock(); value = newValue; lock.unlock() }
    }
}

enum StartError: Error, CustomStringConvertible {
    case permission(String), port(String), other(String)
    var description: String {
        switch self {
        case .permission(let m), .port(let m), .other(let m): m
        }
    }
}

actor Controller {
    let options: Options
    let hub = Hub()
    let injector: InputSink = ProcessInfo.processInfo.environment["COUCHVIEW_RECORD_INPUT"] == "1"
        ? RecordingInjector() : QuartzInjector()
    let token: TokenBox
    private var server: Server?
    private var source: MediaSource?
    private var encoder: Encoder?
    private(set) var url: String?
    /// Why the last run ended on its own (capture stopped, display gone…), for the panel.
    private(set) var lastError: String?
    private let onChange: @Sendable () -> Void

    init(options: Options, onChange: @escaping @Sendable () -> Void = {}) {
        self.options = options
        self.onChange = onChange
        if let saved = System.read("token")?.trimmingCharacters(in: .whitespacesAndNewlines), Token.isWellFormed(saved) {
            token = TokenBox(saved)
        } else {
            let t = Token.generate()
            try? System.write("token", t, secret: true)
            token = TokenBox(t)
        }
    }

    var isRunning: Bool { url != nil }

    @discardableResult
    func start() async throws -> String {
        if let url { return url }
        do {
            // 1. Certificates (not needed for loopback HTTP).
            var pem: PEMPair?
            if !options.devHTTP { pem = try Certificates.ensure() }

            // 2. Source: this is where a missing Screen Recording grant shows up.
            let source: MediaSource = options.testPattern ? TestPattern() : ScreenCapture()
            let size: (width: Int, height: Int)
            do { size = try await source.prepare() } catch SourceError.notPermitted {
                throw StartError.permission("Screen Recording is not allowed for couchview yet")
            }

            // 3. Encoder, wired to the hub.
            let hub = self.hub
            let encoder = try Encoder(width: size.width, height: size.height, bitrateMbps: options.bitrateMbps) { frame in
                hub.encoded(frame)
            }
            hub.reset()
            hub.encoder = encoder

            // 4. Capture running. If macOS stops it later (permission revoked, display
            //    gone), stop everything and say so — never a silently frozen picture.
            if let screen = source as? ScreenCapture {
                screen.onError = { [weak self] error in
                    Task { await self?.captureFailed(error) }
                }
            }
            lastError = nil
            try await source.start(sink: hub)
            self.source = source
            self.encoder = encoder

            // 5. Port last.
            let server = Server()
            let tokenBox = self.token
            let onChange = self.onChange
            let session = ViewerSession(hub: hub, injector: injector, token: { tokenBox.current }, onChange: onChange)
            do {
                try await server.start(
                    port: options.port, devHTTP: options.devHTTP,
                    certificatePEM: pem?.certificate, keyPEM: pem?.privateKey,
                    web: try WebFiles(directory: System.webDirectory), session: session)
            } catch let e as ServerError {
                throw StartError.port(e.description)
            }
            self.server = server
            let url = makeURL()
            self.url = url
            onChange()
            return url
        } catch {
            await teardown()
            throw error
        }
    }

    private func captureFailed(_ error: Error) async {
        guard url != nil else { return }
        lastError = "Screen capture stopped: \(error.localizedDescription)"
        FileHandle.standardError.write(Data("couchview: \(lastError!)\n".utf8))
        await stop()
    }

    func stop() async {
        hub.current?.kick("stopped")
        // Give the bye a moment to reach the phone, so it knows not to reconnect.
        if hub.current != nil { try? await Task.sleep(for: .milliseconds(150)) }
        await teardown()
        onChange()
    }

    private func teardown() async {
        await server?.stop()
        server = nil
        await source?.stop()
        source = nil
        encoder?.invalidate()
        encoder = nil
        hub.encoder = nil
        url = nil
    }

    /// Old URL stops working; the current phone is told why and not auto-reconnected.
    func newPairingCode() {
        let t = Token.generate()
        try? System.write("token", t, secret: true)
        token.current = t
        hub.current?.kick("new-code")
        if url != nil { url = makeURL() }
        onChange()
    }

    func setBitrate(_ mbps: Int) {
        encoder?.setBitrate(mbps)
    }

    private func makeURL() -> String {
        let t = token.current
        if options.devHTTP { return "http://127.0.0.1:\(options.port)/#k=\(t)" }
        return "https://\(System.localHostName):\(options.port)/#k=\(t)"
    }
}

/// The on-disk CA and server certificate. notes/307-certificate-lifecycle.md
enum Certificates {
    static func ensure() throws -> PEMPair {
        let ca: PEMPair
        if let c = System.read("ca.pem"), let k = System.read("ca-key.pem") {
            ca = PEMPair(certificate: c, privateKey: k)
        } else {
            ca = try LocalCA.makeCA()
            try System.write("ca-key.pem", ca.privateKey, secret: true)
            try System.write("ca.pem", ca.certificate)
        }
        try writeCER(ca.certificate)
        let names = [System.localHostName, "localhost"]
        let ips = System.privateIPv4
        if let c = System.read("server.pem"), let k = System.read("server-key.pem"),
           !LocalCA.needsReissue(serverPEM: c, dnsNames: names, ipv4: ips) {
            return PEMPair(certificate: c, privateKey: k)
        }
        let server = try LocalCA.issueServer(ca: ca, dnsNames: names, ipv4: ips + ["127.0.0.1"])
        try System.write("server-key.pem", server.privateKey, secret: true)
        try System.write("server.pem", server.certificate)
        return server
    }

    /// The DER form, named so iOS offers to install it as a profile.
    static var cerURL: URL { System.supportDirectory.appendingPathComponent("couchview-CA.cer") }

    static func writeCER(_ pem: String) throws {
        let der = try LocalCA.derBytes(pem: pem)
        if (try? Data(contentsOf: cerURL)) != Data(der) { try Data(der).write(to: cerURL, options: .atomic) }
    }

    static var fingerprint: String? {
        guard let pem = System.read("ca.pem") else { return nil }
        return try? LocalCA.fingerprintSHA256(pem: pem)
    }
}
