// Fractions → display points, screen clamping, capture sizes.
import Testing
@testable import CouchviewCore

@Suite struct GeometryTests {
    let main = Rect(x: 0, y: 0, width: 1470, height: 956)

    @Test(arguments: [
        (0.0, 0.0, 0.0, 0.0), (0.5, 0.5, 735.0, 478.0), (1.0, 1.0, 1469.0, 955.0),
        (-3.0, 9.0, 0.0, 955.0), (0.999999, 0.0, 1469.0, 0.0),
    ])
    func fractionToPoint(fx: Double, fy: Double, x: Double, y: Double) {
        let p = Geometry.point(fx: fx, fy: fy, in: main)
        #expect(abs(p.x - x) < 0.01 && abs(p.y - y) < 0.01)
    }

    @Test func secondaryDisplayWithNegativeOrigin() {
        let left = Rect(x: -1920, y: -200, width: 1920, height: 1080)
        let p = Geometry.point(fx: 0.5, fy: 0.5, in: left)
        #expect(p.x == -960 && p.y == 340)
    }

    @Test func clampKeepsTheCursorOnARealDisplay() {
        let screens = [Rect(x: 0, y: 0, width: 1470, height: 956), Rect(x: 1470, y: -300, width: 1920, height: 1080)]
        // On a display: unchanged.
        #expect(Geometry.clampToScreens(target: Point(x: 2000, y: -100), current: Point(x: 100, y: 100), screens: screens)
                == Point(x: 2000, y: -100))
        // In the dead corner above the laptop: stays on the laptop's edge.
        #expect(Geometry.clampToScreens(target: Point(x: 500, y: -250), current: Point(x: 500, y: 10), screens: screens)
                == Point(x: 500, y: 0))
        // Far off everything: clamped to the current display.
        #expect(Geometry.clampToScreens(target: Point(x: 99999, y: 99999), current: Point(x: 2000, y: 0), screens: screens)
                == Point(x: 3389, y: 779))
        // No screens known: pass through.
        #expect(Geometry.clampToScreens(target: Point(x: 5, y: 5), current: .init(x: 0, y: 0), screens: []) == Point(x: 5, y: 5))
    }

    @Test(arguments: [
        (2560, 1440, 2560, 1440), (2560, 1664, 2560, 1664), (5120, 2880, 2560, 1440), (3840, 2160, 2560, 1440),
        (1920, 1080, 1920, 1080), (1366, 768, 1366, 768), (1365, 767, 1366, 768), (3441, 1441, 2560, 1072),
        (0, 0, 2, 2), (1, 1, 2, 2),
    ])
    func captureSize(pw: Int, ph: Int, w: Int, h: Int) {
        let s = Geometry.captureSize(pixelWidth: pw, pixelHeight: ph)
        #expect(s.width == w && s.height == h)
        #expect(s.width % 2 == 0 && s.height % 2 == 0 && s.width <= 2560)
    }
}

@Suite struct TokenTests {
    @Test func generatedTokensAreWellFormedAndUnique() {
        var seen = Set<String>()
        for _ in 0..<2000 {
            let t = Token.generate()
            #expect(Token.isWellFormed(t))
            #expect(seen.insert(t).inserted)
        }
    }

    @Test(arguments: [
        ("abc", "abc", true), ("abc", "abd", false), ("abc", "ab", false), ("", "", false), ("a", "", false),
        ("TestTokenOnlyForTestsA", "TestTokenOnlyForTestsA", true), ("TestTokenOnlyForTestsA", "TestTokenOnlyForTestsB", false),
        ("\u{E9}", "e\u{301}", false),   // é precomposed vs decomposed: Swift calls them equal, the bytes differ
    ])
    func equality(_ a: String, _ b: String, _ equal: Bool) {
        #expect(Token.equal(a, b) == equal)
    }

    @Test(arguments: ["", "short", "TestTokenOnlyForTests+", "TestTokenOnlyForTestsAA", "TestTokenOnlyForTests=", "ÄestTokenOnlyForTestsA"])
    func rejectsMalformedSavedTokens(_ t: String) {
        #expect(!Token.isWellFormed(t))
    }
}

@Suite struct AVCTests {
    @Test func codecStrings() {
        #expect(AVC.codecString(avcC: [1, 0x64, 0, 0x2a, 0xff, 0xe1, 0]) == "avc1.64002a")
        #expect(AVC.codecString(avcC: [1, 0x64, 0, 0x33, 0xff, 0xe1, 0]) == "avc1.640033")
        #expect(AVC.codecString(avcC: [1, 0x42, 0xC0, 0x1f, 0xff, 0xe1, 0]) == "avc1.42c01f")
        #expect(AVC.codecString(avcC: [0, 0x64, 0, 0x2a, 0xff, 0xe1, 0]) == nil)
        #expect(AVC.codecString(avcC: [1, 0x64]) == nil)
        #expect(AVC.codecString(avcC: []) == nil)
    }

    @Test func nalLengthSize() {
        #expect(AVC.nalLengthSize(avcC: [1, 0x64, 0, 0x2a, 0xff]) == 4)
        #expect(AVC.nalLengthSize(avcC: [1, 0x64, 0, 0x2a, 0xfd]) == 2)
        #expect(AVC.nalLengthSize(avcC: [1]) == nil)
    }

    @Test func nalTypes() {
        #expect(AVC.nalTypes(avcc: [0, 0, 0, 2, 0x65, 0x88, 0, 0, 0, 1, 0x06]) == [5, 6])
        #expect(AVC.nalTypes(avcc: []) == [])
        #expect(AVC.nalTypes(avcc: [0, 0, 0, 9, 0x65]) == nil, "length runs past the end")
        #expect(AVC.nalTypes(avcc: [0, 0, 0, 0]) == nil, "zero-length NAL")
        #expect(AVC.nalTypes(avcc: [0, 0]) == nil, "truncated length")
    }
}

@Suite struct OptionsTests {
    @Test func defaults() throws {
        let o = try Options.parse([])
        #expect(o == Options() && o.port == 47900 && o.bitrateMbps == 20 && !o.headless)
    }

    @Test func allFlags() throws {
        let o = try Options.parse(["--headless", "--port", "5000", "--test-pattern", "--dev-http", "--bitrate", "35"])
        #expect(o.headless && o.port == 5000 && o.testPattern && o.devHTTP && o.bitrateMbps == 35)
    }

    @Test(arguments: [
        (["--port"], Options.ParseError.missingValue("--port")),
        (["--port", "80"], .badValue("--port", "80")),
        (["--port", "70000"], .badValue("--port", "70000")),
        (["--port", "abc"], .badValue("--port", "abc")),
        (["--bitrate", "1"], .badValue("--bitrate", "1")),
        (["--bitrate", "81"], .badValue("--bitrate", "81")),
        (["--bitrate"], .missingValue("--bitrate")),
        (["--frobnicate"], .unknown("--frobnicate")),
        (["headless"], .unknown("headless")),
    ])
    func errors(_ args: [String], _ expected: Options.ParseError) {
        #expect(throws: expected) { try Options.parse(args) }
    }

    @Test func cocoaLaunchArgumentsAreIgnored() throws {
        let o = try Options.parse(["-psn_0_12345", "-NSDocumentRevisionsDebugMode", "YES", "--headless"])
        #expect(o.headless)
    }

    @Test func helpFlag() throws {
        #expect(try Options.parse(["--help"]).help)
        #expect(try Options.parse(["-h"]).help)
    }
}
