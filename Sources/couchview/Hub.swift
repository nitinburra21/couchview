// The meeting point: media from the source/encoder goes in, and the one current
// viewer's mailbox gets it. Newest viewer wins (notes/304-pairing-and-auth.md).

import CoreMedia
import CouchviewCore
import Foundation

final class Hub: MediaSink, @unchecked Sendable {
    private let lock = NSLock()
    private var viewer: Viewer?
    private var lastConfig: [UInt8]?
    private var lastAvcC: [UInt8] = []
    var encoder: Encoder?

    // Counters for the panel and the phone's stats (read once a second).
    private var bytesSent = 0
    private var framesSent = 0

    // MARK: viewers

    /// Make `v` the viewer; returns the one it replaced.
    func attach(_ v: Viewer) -> Viewer? {
        lock.lock()
        let old = viewer
        viewer = v
        let config = lastConfig
        lock.unlock()
        if let config { v.mailbox.push(.config(config)) }
        encoder?.requestKeyFrame()
        return old
    }

    func detach(_ v: Viewer) {
        lock.lock()
        if viewer === v { viewer = nil }
        lock.unlock()
    }

    var current: Viewer? {
        lock.lock(); defer { lock.unlock() }
        return viewer
    }

    func takeCounters() -> (bytes: Int, frames: Int) {
        lock.lock(); defer { lock.unlock() }
        let r = (bytesSent, framesSent)
        bytesSent = 0
        framesSent = 0
        return r
    }

    // MARK: media in

    func video(_ pixelBuffer: CVPixelBuffer, pts: CMTime) {
        encoder?.encode(pixelBuffer, pts: pts)
    }

    func audio(_ pcm: [Int16], sampleRate: Int, channels: Int, pts: CMTime) {
        guard current != nil, channels > 0, sampleRate > 0 else { return }
        let bytes = Wire.audio(ptsMicros: pts.micros, sampleRate: sampleRate, channels: channels, pcm: pcm)
        let ms = Double(pcm.count / channels) * 1000 / Double(sampleRate)
        send(.audio(bytes, millis: ms))
    }

    /// Called from the encoder's thread, in order.
    func encoded(_ f: EncodedFrame) {
        if f.avcC != lastAvcC, let codec = AVC.codecString(avcC: f.avcC) {
            let config = Wire.config(width: f.width, height: f.height, codec: codec, avcC: f.avcC)
            lock.lock()
            lastAvcC = f.avcC
            lastConfig = config
            lock.unlock()
            send(.config(config))
        }
        let bytes = Wire.video(key: f.key, ptsMicros: f.ptsMicros, avcc: f.avcc)
        lock.lock()
        framesSent += 1
        bytesSent += bytes.count
        lock.unlock()
        send(.video(bytes, key: f.key))
    }

    private func send(_ item: Outgoing) {
        guard let v = current else { return }
        if v.mailbox.push(item) { encoder?.requestKeyFrame() }
    }

    func reset() {
        lock.lock()
        lastConfig = nil
        lastAvcC = []
        lock.unlock()
    }
}
