// The real source: ScreenCaptureKit, main display, picture + system sound.
// Why SCK: notes/203-why-screencapturekit.md

import CoreGraphics
import CoreMedia
import CouchviewCore
import Foundation
import ScreenCaptureKit

final class ScreenCapture: NSObject, MediaSource, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    private let videoQueue = DispatchQueue(label: "couchview.capture.video", qos: .userInteractive)
    private let audioQueue = DispatchQueue(label: "couchview.capture.audio", qos: .userInteractive)
    private var stream: SCStream?
    private var filter: SCContentFilter?
    private var config: SCStreamConfiguration?
    private weak var sink: MediaSink?
    var onError: (@Sendable (Error) -> Void)?

    func prepare() async throws -> (width: Int, height: Int) {
        guard CGPreflightScreenCaptureAccess() else { throw SourceError.notPermitted }
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let display = content.displays.first(where: { $0.displayID == CGMainDisplayID() }) ?? content.displays.first
        else { throw SourceError.noDisplay }
        // Leave couchview's own panel out of the picture.
        let me = content.applications.filter { $0.processID == getpid() }
        let filter = SCContentFilter(display: display, excludingApplications: me, exceptingWindows: [])

        // Capture in real pixels, not points: a Retina display has 2× the pixels.
        let mode = CGDisplayCopyDisplayMode(display.displayID)
        let size = Geometry.captureSize(pixelWidth: mode?.pixelWidth ?? display.width * 2,
                                        pixelHeight: mode?.pixelHeight ?? display.height * 2)
        let c = SCStreamConfiguration()
        c.width = size.width
        c.height = size.height
        c.minimumFrameInterval = CMTime(value: 1, timescale: 60)
        // NV12 is what the H.264 encoder eats natively — no colour conversion pass.
        c.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        c.colorMatrix = CGDisplayStream.yCbCrMatrix_ITU_R_709_2
        c.queueDepth = 6
        c.showsCursor = true
        c.capturesAudio = true
        c.sampleRate = 48_000
        c.channelCount = 2
        c.excludesCurrentProcessAudio = true
        self.filter = filter
        self.config = c
        return size
    }

    func start(sink: MediaSink) async throws {
        guard let filter, let config else { throw SourceError.noDisplay }
        self.sink = sink
        let s = SCStream(filter: filter, configuration: config, delegate: self)
        try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: videoQueue)
        try s.addStreamOutput(self, type: .audio, sampleHandlerQueue: audioQueue)
        try await s.startCapture()
        stream = s
    }

    func stop() async {
        try? await stream?.stopCapture()
        stream = nil
        sink = nil
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        onError?(error)
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sb: CMSampleBuffer, of type: SCStreamOutputType) {
        guard sb.isValid, let sink else { return }
        switch type {
        case .screen:
            // Only .complete frames carry a new picture; .idle means "nothing changed".
            guard let attachments = CMSampleBufferGetSampleAttachmentsArray(sb, createIfNecessary: false)
                    as? [[SCStreamFrameInfo: Any]],
                  let raw = attachments.first?[.status] as? Int,
                  SCFrameStatus(rawValue: raw) == .complete,
                  let pb = sb.imageBuffer
            else { return }
            sink.video(pb, pts: sb.presentationTimeStamp)
        case .audio:
            guard let (pcm, rate, channels) = Self.interleavedPCM(sb) else { return }
            sink.audio(pcm, sampleRate: rate, channels: channels, pts: sb.presentationTimeStamp)
        default:
            break
        }
    }

    /// SCK delivers Float32, usually planar (one buffer per channel). Flatten to
    /// interleaved Int16 — what the wire carries (notes/210-why-raw-pcm-audio-in-v1.md).
    static func interleavedPCM(_ sb: CMSampleBuffer) -> ([Int16], Int, Int)? {
        guard let fd = sb.formatDescription,
              let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(fd)?.pointee,
              asbd.mFormatID == kAudioFormatLinearPCM,
              asbd.mFormatFlags & kAudioFormatFlagIsFloat != 0, asbd.mBitsPerChannel == 32
        else { return nil }
        let frames = sb.numSamples
        let channels = Int(asbd.mChannelsPerFrame)
        guard frames > 0, channels > 0 else { return nil }
        let planar = asbd.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0
        var planes = [[Float]](repeating: [], count: channels)
        do {
            try sb.withAudioBufferList { list, _ in
                if planar {
                    for (c, buffer) in list.enumerated() where c < channels {
                        guard let data = buffer.mData else { continue }
                        let p = data.assumingMemoryBound(to: Float.self)
                        planes[c] = Array(UnsafeBufferPointer(start: p, count: frames))
                    }
                } else if let buffer = list.first, let data = buffer.mData {
                    let p = data.assumingMemoryBound(to: Float.self)
                    for c in 0..<channels { planes[c] = (0..<frames).map { p[$0 * channels + c] } }
                }
            }
        } catch { return nil }
        if planes.contains(where: { $0.count != frames }) { return nil }
        return (PCM.interleave(planes: planes), Int(asbd.mSampleRate), channels)
    }
}
