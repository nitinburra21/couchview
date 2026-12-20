// Wire.pack against the golden bytes web/wire.js also reads. notes/112-wire-protocol.md
import Foundation
import Testing
@testable import CouchviewCore

@Suite struct WireTests {
    struct Golden: Decodable {
        struct Config: Decodable { var hex: String; var width: Int; var height: Int; var codec: String; var avcC: [UInt8] }
        struct Video: Decodable { var hex: String; var key: Bool; var pts: Int64; var data: [UInt8] }
        struct Audio: Decodable { var hex: String; var pts: Int64; var rate: Int; var channels: Int; var pcm: [Int16] }
        var config: Config; var video: Video; var audio: Audio
    }

    static let golden: Golden = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Tests/fixtures/wire-golden.json")
        return try! JSONDecoder().decode(Golden.self, from: Data(contentsOf: url))
    }()

    static func hex(_ b: [UInt8]) -> String { b.map { String(format: "%02x", $0) }.joined() }

    @Test func config() {
        let g = Self.golden.config
        #expect(Self.hex(Wire.config(width: g.width, height: g.height, codec: g.codec, avcC: g.avcC)) == g.hex)
    }

    @Test func video() {
        let g = Self.golden.video
        #expect(Self.hex(Wire.video(key: g.key, ptsMicros: g.pts, avcc: g.data)) == g.hex)
    }

    @Test func audio() {
        let g = Self.golden.audio
        #expect(Self.hex(Wire.audio(ptsMicros: g.pts, sampleRate: g.rate, channels: g.channels, pcm: g.pcm)) == g.hex)
    }

    @Test func headerSizes() {
        #expect(Wire.video(key: false, ptsMicros: 0, avcc: []).count == Wire.videoHeader)
        #expect(Wire.audio(ptsMicros: 0, sampleRate: 48000, channels: 2, pcm: []).count == Wire.audioHeader)
    }

    @Test func oversizedDimensionsAreClamped() {
        let b = Wire.config(width: 100_000, height: -3, codec: "avc1.640033", avcC: [1, 2, 3])
        #expect(b[1] == 0xFF && b[2] == 0xFF && b[3] == 0 && b[4] == 0)
    }

    @Test(arguments: [
        (Float(0), Int16(0)), (1, 32767), (-1, -32767), (2, 32767), (-2, -32767),
        (0.5, 16384), (.nan, 0), (.infinity, 0), (-.infinity, 0), (Float.leastNonzeroMagnitude, 0),
    ] as [(Float, Int16)])
    func pcmConversion(_ f: Float, _ expected: Int16) {
        #expect(PCM.toInt16(f) == expected)
    }

    @Test func interleave() {
        #expect(PCM.interleave(planes: [[0.5, -0.5], [1, -1]]) == [16384, 32767, -16384, -32767])
        #expect(PCM.interleave(planes: []) == [])
        #expect(PCM.interleave(planes: [[0.1, 0.2, 0.3]]).count == 3)
        // A short second plane must not crash; missing samples are silence.
        #expect(PCM.interleave(planes: [[1, 1], [1]]) == [32767, 32767, 32767, 0])
    }
}
