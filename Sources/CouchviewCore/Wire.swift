// Binary media messages, Mac → phone. Layout: notes/112-wire-protocol.md.
// Little-endian throughout. The phone's reader is web/wire.js; the two are held
// together by the same golden bytes in both test suites.

public enum Wire {
    public enum Kind: UInt8 { case config = 1, video = 2, audio = 3 }

    public static func config(width: Int, height: Int, codec: String, avcC: [UInt8]) -> [UInt8] {
        let c = Array(codec.utf8.prefix(255))
        var out: [UInt8] = [Kind.config.rawValue]
        out.reserveCapacity(6 + c.count + avcC.count)
        put16(&out, UInt16(clamping: width))
        put16(&out, UInt16(clamping: height))
        out.append(UInt8(c.count))
        out += c
        out += avcC
        return out
    }

    public static func video(key: Bool, ptsMicros: Int64, avcc: [UInt8]) -> [UInt8] {
        var out: [UInt8] = [Kind.video.rawValue, key ? 1 : 0]
        out.reserveCapacity(10 + avcc.count)
        put64(&out, ptsMicros)
        out += avcc
        return out
    }

    public static let videoHeader = 10
    public static let audioHeader = 16

    public static func audio(ptsMicros: Int64, sampleRate: Int, channels: Int, pcm: [Int16]) -> [UInt8] {
        var out: [UInt8] = [Kind.audio.rawValue, UInt8(clamping: channels), 0, 0]
        out.reserveCapacity(audioHeader + pcm.count * 2)
        put32(&out, UInt32(clamping: sampleRate))
        put64(&out, ptsMicros)
        for s in pcm {
            let u = UInt16(bitPattern: s)
            out.append(UInt8(u & 0xFF))
            out.append(UInt8(u >> 8))
        }
        return out
    }

    static func put16(_ o: inout [UInt8], _ v: UInt16) {
        o.append(UInt8(v & 0xFF)); o.append(UInt8(v >> 8))
    }
    static func put32(_ o: inout [UInt8], _ v: UInt32) {
        for k in 0..<4 { o.append(UInt8((v >> (8 * UInt32(k))) & 0xFF)) }
    }
    static func put64(_ o: inout [UInt8], _ v: Int64) {
        let u = UInt64(bitPattern: v)
        for k in 0..<8 { o.append(UInt8((u >> (8 * UInt64(k))) & 0xFF)) }
    }
}

/// Float PCM (planar or interleaved) → interleaved Int16, clamped. SCK hands us
/// planar Float32; the phone wants the compact interleaved form.
public enum PCM {
    public static func interleave(planes: [[Float]]) -> [Int16] {
        guard let frames = planes.first?.count else { return [] }
        var out = [Int16](repeating: 0, count: frames * planes.count)
        for (c, plane) in planes.enumerated() {
            for i in 0..<min(frames, plane.count) {
                out[i * planes.count + c] = toInt16(plane[i])
            }
        }
        return out
    }

    @inline(__always)
    public static func toInt16(_ f: Float) -> Int16 {
        guard f.isFinite else { return 0 }
        return Int16((max(-1, min(1, f)) * 32767).rounded())
    }
}
