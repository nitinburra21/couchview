// The panel's view of the world, on the main actor. notes/114-menu-bar-panel-contract.md

import AppKit
import Combine
import CouchviewCore
import Foundation

@MainActor
final class AppModel: ObservableObject {
    enum Phase: Equatable { case stopped, starting, waiting, streaming(String), failed(String) }
    enum Quality: Int, CaseIterable, Identifiable {
        case balanced = 12, high = 20, max = 35
        var id: Int { rawValue }
        var label: String {
            switch self { case .balanced: "Balanced"; case .high: "High"; case .max: "Max" }
        }
    }

    @Published var phase: Phase = .stopped
    @Published var url: String?
    @Published var qr: NSImage?
    @Published var canRecord = System.canRecordScreen
    @Published var canControl = System.canPostEvents
    @Published var fingerprint: String? = Certificates.fingerprint
    @Published var fps = 0
    @Published var mbps = 0.0
    @Published var quality: Quality = .high {
        didSet { let q = quality.rawValue; Task { await controller.setBitrate(q) } }
    }

    let options: Options
    private(set) var controller: Controller!
    private var ticker: Timer?

    init(options: Options) {
        var o = options
        o.bitrateMbps = Quality(rawValue: options.bitrateMbps)?.rawValue ?? options.bitrateMbps
        self.options = o
        quality = Quality(rawValue: o.bitrateMbps) ?? .high
        controller = Controller(options: o) { [weak self] in
            Task { @MainActor in await self?.refresh() }
        }
        ticker = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    var isRunning: Bool {
        switch phase { case .waiting, .streaming: true; default: false }
    }

    func toggle() {
        if isRunning { stop() } else { start() }
    }

    func start() {
        phase = .starting
        Task {
            do {
                try await controller.start()
                await refresh()
            } catch {
                phase = .failed(String(describing: error))
                refreshPermissions()
            }
        }
    }

    func stop() {
        Task {
            await controller.stop()
            await refresh()
        }
    }

    func newCode() {
        Task { await controller.newPairingCode(); await refresh() }
    }

    func sendCertificate() {
        _ = try? Certificates.ensure()
        fingerprint = Certificates.fingerprint
        System.airDrop(Certificates.cerURL)
    }

    func revealCertificate() {
        _ = try? Certificates.ensure()
        fingerprint = Certificates.fingerprint
        NSWorkspace.shared.activateFileViewerSelecting([Certificates.cerURL])
    }

    func fixScreenRecording() {
        System.askForScreenRecording()
        System.openPrivacySettings("Privacy_ScreenCapture")
    }

    func fixAccessibility() {
        System.askForAccessibility()
        System.openPrivacySettings("Privacy_Accessibility")
    }

    func refreshPermissions() {
        canRecord = System.canRecordScreen
        canControl = System.canPostEvents
    }

    func refresh() async {
        let url = await controller.url
        if url != self.url {
            self.url = url
            qr = url.map { System.qrImage($0) }
        }
        if url == nil {
            if let why = await controller.lastError { phase = .failed(why) }
            else if case .failed = phase {} else if phase != .starting { phase = .stopped }
        } else if let v = controller.hub.current {
            phase = .streaming(v.peer)
        } else {
            phase = .waiting
        }
        fingerprint = Certificates.fingerprint
    }

    private func tick() {
        let c = controller.hub.takeCounters()
        fps = c.frames
        mbps = Double(c.bytes) * 8 / 1_000_000
        refreshPermissions()
    }
}
