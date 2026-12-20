// H.264 on the M4's media engine. Settings and why: notes/204-why-videotoolbox-h264.md.
// Keyframes on demand, including for a still screen: notes/305-backpressure-and-keyframes.md.

import CoreMedia
import CouchviewCore
import Foundation
import VideoToolbox

struct EncodedFrame: Sendable {
    var key: Bool
    var ptsMicros: Int64
    var avcc: [UInt8]
    /// The avcC record (SPS + PPS) this frame decodes with.
    var avcC: [UInt8]
    var width: Int
    var height: Int
}

enum EncoderError: Error, CustomStringConvertible {
    case create(OSStatus)
    var description: String {
        switch self { case .create(let s): "VideoToolbox refused to create an H.264 session (\(s))" }
    }
}

final class Encoder: @unchecked Sendable {
    let width: Int, height: Int
    // Recursive: VideoToolbox may call the output handler *inside* EncodeFrame, and
    // that handler can end in requestKeyFrame() on this same thread.
    private let lock = NSRecursiveLock()
    private var session: VTCompressionSession?
    private var forceKey = true
    private var lastBuffer: CVPixelBuffer?
    private var lastPTS = CMTime.invalid
    private var lastSubmit = Date.distantPast
    private var lastForced = Date.distantPast
    private let onFrame: @Sendable (EncodedFrame) -> Void

    init(width: Int, height: Int, bitrateMbps: Int, onFrame: @escaping @Sendable (EncodedFrame) -> Void) throws {
        self.width = width
        self.height = height
        self.onFrame = onFrame
        var s: VTCompressionSession?
        let spec = [kVTVideoEncoderSpecification_EnableHardwareAcceleratedVideoEncoder: true] as CFDictionary
        let status = VTCompressionSessionCreate(
            allocator: nil, width: Int32(width), height: Int32(height), codecType: kCMVideoCodecType_H264,
            encoderSpecification: spec, imageBufferAttributes: nil, compressedDataAllocator: nil,
            outputCallback: nil, refcon: nil, compressionSessionOut: &s)
        guard status == noErr, let s else { throw EncoderError.create(status) }
        func set(_ key: CFString, _ value: CFTypeRef) { VTSessionSetProperty(s, key: key, value: value) }
        set(kVTCompressionPropertyKey_RealTime, kCFBooleanTrue)
        set(kVTCompressionPropertyKey_ProfileLevel, kVTProfileLevel_H264_High_AutoLevel)
        // No B-frames: every frame can be shown the moment it is decoded.
        set(kVTCompressionPropertyKey_AllowFrameReordering, kCFBooleanFalse)
        set(kVTCompressionPropertyKey_ExpectedFrameRate, 60 as CFNumber)
        // Safety keyframe every 10 s; normally keyframes come on demand.
        set(kVTCompressionPropertyKey_MaxKeyFrameInterval, 600 as CFNumber)
        set(kVTCompressionPropertyKey_MaxKeyFrameIntervalDuration, 10 as CFNumber)
        set(kVTCompressionPropertyKey_ColorPrimaries, kCMFormatDescriptionColorPrimaries_ITU_R_709_2)
        set(kVTCompressionPropertyKey_TransferFunction, kCMFormatDescriptionTransferFunction_ITU_R_709_2)
        set(kVTCompressionPropertyKey_YCbCrMatrix, kCMFormatDescriptionYCbCrMatrix_ITU_R_709_2)
        session = s
        setBitrate(bitrateMbps)
        VTCompressionSessionPrepareToEncodeFrames(s)
    }

    deinit { invalidate() }

    func setBitrate(_ mbps: Int) {
        lock.lock(); defer { lock.unlock() }
        guard let session else { return }
        let bps = mbps * 1_000_000
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AverageBitRate, value: bps as CFNumber)
        // Hard cap: 1.5× the average over any one second, in *bytes*.
        let limits = [Double(bps) * 1.5 / 8, 1.0] as CFArray
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_DataRateLimits, value: limits)
    }

    func encode(_ pb: CVPixelBuffer, pts: CMTime) {
        lock.lock(); defer { lock.unlock() }
        lastBuffer = pb
        submit(pb, pts: pts)
    }

    /// Ask for a keyframe. Rate-limited to one per 250 ms. If the screen is still (no
    /// frame for 100 ms), re-encode the last picture now — otherwise a new viewer would
    /// wait for something on screen to change (notes/403-a-still-screen-needs-a-refresh-frame.md).
    func requestKeyFrame() {
        lock.lock(); defer { lock.unlock() }
        let now = Date()
        guard now.timeIntervalSince(lastForced) >= 0.25 else { return }
        lastForced = now
        forceKey = true
        if now.timeIntervalSince(lastSubmit) > 0.1, let pb = lastBuffer {
            submit(pb, pts: .hostNow)
        }
    }

    func invalidate() {
        lock.lock(); defer { lock.unlock() }
        if let session {
            VTCompressionSessionCompleteFrames(session, untilPresentationTimeStamp: .invalid)
            VTCompressionSessionInvalidate(session)
        }
        session = nil
        lastBuffer = nil
    }

    /// Caller holds the lock.
    private func submit(_ pb: CVPixelBuffer, pts: CMTime) {
        guard let session else { return }
        // Timestamps must strictly increase; a refresh frame could otherwise tie.
        var pts = pts
        if lastPTS.isValid, pts <= lastPTS { pts = lastPTS + CMTime(value: 1, timescale: 1_000_000) }
        lastPTS = pts
        lastSubmit = Date()
        let props: CFDictionary? = forceKey ? [kVTEncodeFrameOptionKey_ForceKeyFrame: true] as CFDictionary : nil
        forceKey = false
        let (w, h, onFrame) = (width, height, self.onFrame)
        VTCompressionSessionEncodeFrame(
            session, imageBuffer: pb, presentationTimeStamp: pts, duration: .invalid,
            frameProperties: props, infoFlagsOut: nil
        ) { status, _, sb in
            guard status == noErr, let sb, let frame = Self.unpack(sb, width: w, height: h) else { return }
            onFrame(frame)
        }
    }

    /// CMSampleBuffer → bytes. VideoToolbox already emits AVCC (4-byte length-prefixed
    /// NAL units), which is exactly what WebCodecs takes — no Annex B conversion.
    static func unpack(_ sb: CMSampleBuffer, width: Int, height: Int) -> EncodedFrame? {
        guard let block = sb.dataBuffer, let fd = sb.formatDescription else { return nil }
        let length = CMBlockBufferGetDataLength(block)
        var bytes = [UInt8](repeating: 0, count: length)
        guard CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: length, destination: &bytes) == noErr
        else { return nil }
        var key = true
        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sb, createIfNecessary: false) as? [[CFString: Any]],
           let notSync = attachments.first?[kCMSampleAttachmentKey_NotSync] as? Bool {
            key = !notSync
        }
        guard let atoms = CMFormatDescriptionGetExtension(fd, extensionKey: kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms)
                as? [String: Any],
              let avcC = atoms["avcC"] as? Data
        else { return nil }
        let dims = CMVideoFormatDescriptionGetDimensions(fd)
        return EncodedFrame(
            key: key, ptsMicros: sb.presentationTimeStamp.micros, avcc: bytes, avcC: [UInt8](avcC),
            width: dims.width > 0 ? Int(dims.width) : width, height: dims.height > 0 ? Int(dims.height) : height)
    }
}
