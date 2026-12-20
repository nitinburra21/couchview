// A source of picture and sound. Two implementations: the real screen
// (Capture.swift) and a synthetic one that needs no permissions (TestPattern.swift).

import CoreMedia
import CoreVideo

/// Where a source delivers. Called on the source's own queues.
protocol MediaSink: AnyObject, Sendable {
    func video(_ pixelBuffer: CVPixelBuffer, pts: CMTime)
    /// Interleaved Int16 PCM.
    func audio(_ pcm: [Int16], sampleRate: Int, channels: Int, pts: CMTime)
}

protocol MediaSource: AnyObject, Sendable {
    /// Decide the picture size (and check access) before anything is delivered.
    func prepare() async throws -> (width: Int, height: Int)
    func start(sink: MediaSink) async throws
    func stop() async
}

enum SourceError: Error, CustomStringConvertible {
    case noDisplay, notPermitted, poolFailed
    var description: String {
        switch self {
        case .noDisplay: "no display to capture"
        case .notPermitted: "Screen Recording permission is missing"
        case .poolFailed: "could not allocate pixel buffers"
        }
    }
}

extension CMTime {
    var micros: Int64 {
        guard isValid, isNumeric else { return 0 }
        return CMTimeConvertScale(self, timescale: 1_000_000, method: .roundHalfAwayFromZero).value
    }

    /// Now on the host clock — the same clock ScreenCaptureKit stamps frames with, so
    /// synthetic and refresh frames share the timeline (notes/303-av-sync.md).
    static var hostNow: CMTime { CMClockGetTime(CMClockGetHostTimeClock()) }
}
