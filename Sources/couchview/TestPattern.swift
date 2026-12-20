// A synthetic source: a moving picture and a beep once a second, on the same host
// clock as real capture. It needs no permissions, so the whole pipeline can be run
// and tested without Screen Recording (notes/113-launch-contract.md, --test-pattern).

import AppKit
import CoreMedia
import CoreVideo
import Foundation

final class TestPattern: MediaSource, @unchecked Sendable {
    let width: Int, height: Int
    private let queue = DispatchQueue(label: "couchview.testpattern", qos: .userInteractive)
    private var videoTimer: DispatchSourceTimer?
    private var audioTimer: DispatchSourceTimer?
    private var pool: CVPixelBufferPool?
    private var frame = 0
    private var sampleClock: Int64 = 0      // samples sent so far
    private var audioStart = CMTime.invalid
    private weak var sink: MediaSink?

    init(width: Int = 1920, height: Int = 1080) {
        self.width = width
        self.height = height
    }

    func prepare() async throws -> (width: Int, height: Int) {
        let attrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:],
        ]
        guard CVPixelBufferPoolCreate(nil, nil, attrs as CFDictionary, &pool) == kCVReturnSuccess else {
            throw SourceError.poolFailed
        }
        return (width, height)
    }

    func start(sink: MediaSink) async throws {
        self.sink = sink
        // One start instant for picture and sound, so the flash and the beep coincide.
        audioStart = .hostNow
        let v = DispatchSource.makeTimerSource(queue: queue)
        v.schedule(deadline: .now(), repeating: .nanoseconds(1_000_000_000 / 60), leeway: .milliseconds(1))
        v.setEventHandler { [weak self] in self?.drawFrame() }
        let a = DispatchSource.makeTimerSource(queue: queue)
        a.schedule(deadline: .now(), repeating: .milliseconds(10), leeway: .milliseconds(1))
        a.setEventHandler { [weak self] in self?.pumpAudio() }
        videoTimer = v
        audioTimer = a
        v.resume()
        a.resume()
    }

    func stop() async {
        videoTimer?.cancel()
        audioTimer?.cancel()
        videoTimer = nil
        audioTimer = nil
        sink = nil
    }

    private func drawFrame() {
        guard let pool, let sink else { return }
        var pb: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb) == kCVReturnSuccess, let pb else { return }
        let pts = CMTime.hostNow
        frame += 1
        CVPixelBufferLockBaseAddress(pb, [])
        defer { CVPixelBufferUnlockBaseAddress(pb, []) }
        guard let ctx = CGContext(
            data: CVPixelBufferGetBaseAddress(pb), width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(pb), space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return }
        let w = CGFloat(width), h = CGFloat(height)
        let t = max(0, (pts - audioStart).seconds)
        ctx.setFillColor(CGColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        // Colour bars: easy to spot chroma or range mistakes.
        let bars: [(CGFloat, CGFloat, CGFloat)] = [(1, 1, 1), (1, 1, 0), (0, 1, 1), (0, 1, 0), (1, 0, 1), (1, 0, 0), (0, 0, 1)]
        for (i, c) in bars.enumerated() {
            ctx.setFillColor(CGColor(red: c.0 * 0.75, green: c.1 * 0.75, blue: c.2 * 0.75, alpha: 1))
            ctx.fill(CGRect(x: w * CGFloat(i) / 7, y: h * 0.5, width: w / 7, height: h * 0.3))
        }
        // A bar sweeping once a second makes dropped or stuttering frames obvious.
        let x = CGFloat(t.truncatingRemainder(dividingBy: 1)) * (w - 40)
        ctx.setFillColor(CGColor(red: 1, green: 0.55, blue: 0.1, alpha: 1))
        ctx.fill(CGRect(x: x, y: h * 0.08, width: 40, height: h * 0.5))
        // A flash on each whole second, the same instant as the beep — lip-sync check.
        if t.truncatingRemainder(dividingBy: 1) < 0.1 {
            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
            ctx.fill(CGRect(x: w - 160, y: h - 160, width: 120, height: 120))
        }
        let ns = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = ns
        let text = String(format: "couchview test pattern   frame %06d   %.2f s", frame, t)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: h / 22, weight: .semibold),
            .foregroundColor: NSColor.white,
        ]
        (text as NSString).draw(at: NSPoint(x: 40, y: h * 0.94 - h / 22), withAttributes: attrs)
        NSGraphicsContext.restoreGraphicsState()
        sink.video(pb, pts: pts)
    }

    /// 10 ms of 48 kHz stereo per tick; a 440 Hz beep for the first 100 ms of each second.
    /// Timestamps come from a sample counter, not the timer, so they never drift or overlap.
    private func pumpAudio() {
        guard let sink else { return }
        let rate: Int64 = 48_000
        let due = Int64((CMTime.hostNow - audioStart).seconds * Double(rate))
        while sampleClock + 480 <= due {
            var pcm = [Int16](repeating: 0, count: 480 * 2)
            for i in 0..<480 {
                let n = sampleClock + Int64(i)
                if n % rate < rate / 10 {
                    let s = Int16(sin(2 * Double.pi * 440 * Double(n) / Double(rate)) * 9000)
                    pcm[i * 2] = s
                    pcm[i * 2 + 1] = s
                }
            }
            let pts = audioStart + CMTime(value: sampleClock, timescale: CMTimeScale(rate))
            sink.audio(pcm, sampleRate: Int(rate), channels: 2, pts: pts)
            sampleClock += 480
        }
    }
}
