// The menu-bar app. notes/213-why-a-swiftui-menu-bar-app.md · notes/114-menu-bar-panel-contract.md

import AppKit
import CouchviewCore
import SwiftUI

@MainActor
enum Launch {
    static var options = Options()
}

struct CouchviewApp: App {
    @StateObject private var model = AppModel(options: Launch.options)

    init() {
        // No Dock icon, even when run as a bare binary (the .app sets LSUIElement too).
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        MenuBarExtra {
            PanelView(model: model)
        } label: {
            Image(systemName: {
                if case .streaming = model.phase { return "tv.fill" }
                return model.isRunning ? "tv" : "tv.slash"
            }())
        }
        .menuBarExtraStyle(.window)
    }
}

struct PanelView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Button(action: model.toggle) {
                Text(model.isRunning ? "Stop" : (model.phase == .starting ? "Starting…" : "Start"))
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .disabled(model.phase == .starting)

            if let url = model.url {
                VStack(spacing: 6) {
                    if let qr = model.qr {
                        Image(nsImage: qr).interpolation(.none).resizable().frame(width: 200, height: 200)
                    }
                    Text(url).font(.caption.monospaced()).textSelection(.enabled).lineLimit(3)
                    Text("Scan with the iPhone camera, then Share → Add to Home Screen.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }

            Divider()
            permissions
            Divider()
            iphoneSetup
            Divider()
            Picker("Quality", selection: $model.quality) {
                ForEach(AppModel.Quality.allCases) { q in Text("\(q.label) \(q.rawValue)").tag(q) }
            }
            .pickerStyle(.segmented)
            HStack {
                Button("New pairing code", action: model.newCode)
                Spacer()
                Button("Quit") {
                    Task { await model.controller.stop(); NSApp.terminate(nil) }
                }
            }
        }
        .padding(16)
        .frame(width: 320)
        .onAppear { model.refreshPermissions() }
    }

    private var header: some View {
        HStack {
            Text("couchview").font(.headline)
            Spacer()
            Text(statusText).font(.subheadline).foregroundStyle(statusColor)
        }
    }

    private var statusText: String {
        switch model.phase {
        case .stopped: "Stopped"
        case .starting: "Starting…"
        case .waiting: "Waiting for iPhone"
        case .streaming(let peer): "Streaming to \(peer) · \(model.fps) fps · \(String(format: "%.1f", model.mbps)) Mbps"
        case .failed(let why): why
        }
    }

    private var statusColor: Color {
        switch model.phase {
        case .streaming: .green
        case .failed: .red
        default: .secondary
        }
    }

    private var permissions: some View {
        VStack(alignment: .leading, spacing: 6) {
            permissionRow("Screen Recording", ok: model.canRecord, fix: model.fixScreenRecording)
            permissionRow("Accessibility (clicks)", ok: model.canControl, fix: model.fixAccessibility)
        }
    }

    private func permissionRow(_ name: String, ok: Bool, fix: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(ok ? .green : .orange)
            Text(name)
            Spacer()
            if !ok { Button("Open Settings", action: fix).controlSize(.small) }
        }
    }

    private var iphoneSetup: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("iPhone setup (once)").font(.subheadline.bold())
            HStack {
                Button("Send certificate via AirDrop…", action: model.sendCertificate)
                Button("Show in Finder", action: model.revealCertificate)
            }
            .controlSize(.small)
            Text("Then on the iPhone: Settings → Profile Downloaded → Install, and General → About → Certificate Trust Settings → turn on “couchview local CA”.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let fp = model.fingerprint {
                Text("SHA-256 " + fp).font(.system(size: 9).monospaced()).foregroundStyle(.secondary)
                    .textSelection(.enabled).lineLimit(3)
            }
        }
    }
}
