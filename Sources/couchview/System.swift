// Small facts about this Mac: its names, its addresses, its permissions, where our
// files live, and the two bits of Cocoa plumbing (QR codes, AirDrop).

import AppKit
import ApplicationServices
import CoreImage
import CoreImage.CIFilterBuiltins
import CouchviewCore
import Foundation
import SystemConfiguration

enum System {
    // MARK: names and addresses

    /// "Nitins-MacBook-Air-2.local" — the Bonjour name. It survives DHCP changing
    /// the IP, which is why the QR code uses it (notes/307-certificate-lifecycle.md).
    static var localHostName: String {
        let name = (SCDynamicStoreCopyLocalHostName(nil) as String?) ?? "localhost"
        return name + ".local"
    }

    /// Up, non-loopback IPv4 addresses in the private ranges.
    static var privateIPv4: [String] {
        var out: [String] = []
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0, let first = head else { return [] }
        defer { freeifaddrs(head) }
        for p in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let flags = Int32(p.pointee.ifa_flags)
            guard let sa = p.pointee.ifa_addr, sa.pointee.sa_family == UInt8(AF_INET),
                  flags & IFF_UP != 0, flags & IFF_LOOPBACK == 0
            else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(sa, socklen_t(sa.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                let s = String(decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
                if let b = LocalCA.parseIPv4(s), LocalCA.isPrivate(b), !out.contains(s) { out.append(s) }
            }
        }
        return out
    }

    // MARK: files

    static var supportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("couchview", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                 attributes: [.posixPermissions: 0o700])
        return dir
    }

    static func read(_ name: String) -> String? {
        try? String(contentsOf: supportDirectory.appendingPathComponent(name), encoding: .utf8)
    }

    /// Written atomically; secrets get 0600 before any content lands.
    static func write(_ name: String, _ text: String, secret: Bool = false) throws {
        let url = supportDirectory.appendingPathComponent(name)
        let tmp = supportDirectory.appendingPathComponent(".\(name).tmp")
        FileManager.default.createFile(atPath: tmp.path, contents: nil,
                                       attributes: [.posixPermissions: secret ? 0o600 : 0o644])
        let h = try FileHandle(forWritingTo: tmp)
        try h.write(contentsOf: Data(text.utf8))
        try h.close()
        _ = try FileManager.default.replaceItemAt(url, withItemAt: tmp)
    }

    // MARK: web files

    /// The page lives in Contents/Resources/web inside the .app, or in the source
    /// tree's web/ folder when run with `swift run`.
    static var webDirectory: URL {
        if let r = Bundle.main.resourceURL?.appendingPathComponent("web"),
           FileManager.default.fileExists(atPath: r.appendingPathComponent("index.html").path) {
            return r
        }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("web")
    }

    // MARK: permissions (notes/211-two-macos-permissions.md)

    static var canRecordScreen: Bool { CGPreflightScreenCaptureAccess() }
    static var canPostEvents: Bool { AXIsProcessTrusted() }

    static func askForScreenRecording() { _ = CGRequestScreenCaptureAccess() }

    static func askForAccessibility() {
        let key = "AXTrustedCheckOptionPrompt"  // kAXTrustedCheckOptionPrompt, spelled out: the C global is not concurrency-safe
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    static func openPrivacySettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: QR codes

    /// The QR matrix: true = dark module. Used for both the panel image and the
    /// text version printed by --headless.
    static func qrModules(_ text: String) -> [[Bool]] {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8)
        f.correctionLevel = "M"
        guard let image = f.outputImage,
              let cg = CIContext().createCGImage(image, from: image.extent)
        else { return [] }
        let w = cg.width, h = cg.height
        var pixels = [UInt8](repeating: 255, count: w * h)
        guard let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return [] }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        return (0..<h).map { y in (0..<w).map { x in pixels[y * w + x] < 128 } }
    }

    static func qrImage(_ text: String, size: CGFloat = 220) -> NSImage {
        let m = qrModules(text)
        let n = m.count + 4  // quiet zone of 2 modules on each side
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: size, height: size).fill()
        NSColor.black.setFill()
        let cell = size / CGFloat(n)
        for (y, row) in m.enumerated() {
            for (x, dark) in row.enumerated() where dark {
                NSRect(x: CGFloat(x + 2) * cell, y: size - CGFloat(y + 3) * cell, width: cell, height: cell).fill()
            }
        }
        image.unlockFocus()
        return image
    }

    /// Two rows per character with half blocks, so the code stays square in a terminal.
    static func qrText(_ text: String) -> String {
        var m = qrModules(text)
        guard !m.isEmpty else { return "" }
        let pad = [Bool](repeating: false, count: m[0].count + 4)
        m = m.map { [false, false] + $0 + [false, false] }
        m = [pad, pad] + m + [pad, pad]
        if m.count % 2 == 1 { m.append(pad) }
        var out = ""
        for y in stride(from: 0, to: m.count, by: 2) {
            for x in 0..<m[y].count {
                // Inverted: terminals are usually dark, and a QR needs dark-on-light.
                switch (m[y][x], m[y + 1][x]) {
                case (false, false): out += "█"
                case (true, false): out += "▄"
                case (false, true): out += "▀"
                case (true, true): out += " "
                }
            }
            out += "\n"
        }
        return out
    }

    // MARK: AirDrop

    @MainActor
    static func airDrop(_ file: URL) {
        guard let service = NSSharingService(named: .sendViaAirDrop) else {
            NSWorkspace.shared.activateFileViewerSelecting([file])
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        service.perform(withItems: [file])
    }
}
