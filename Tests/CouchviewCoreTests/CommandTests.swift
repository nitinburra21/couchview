// Command.parse — the only door from the phone into the Mac. Drop, don't crash.
// notes/112-wire-protocol.md · notes/117-nonfunctional-requirements.md (N7)
import Foundation
import Testing
@testable import CouchviewCore

@Suite struct CommandTests {
    @Test(arguments: [
        (#"{"t":"hello","token":"abc"}"#, Command.hello(token: "abc")),
        (#"{"t":"key-frame"}"#, .keyFrame),
        (#"{"t":"tap","x":0.25,"y":0.75}"#, .tap(x: 0.25, y: 0.75, button: .left, count: 1)),
        (#"{"t":"tap","x":0.5,"y":0.5,"b":"right","n":1}"#, .tap(x: 0.5, y: 0.5, button: .right, count: 1)),
        (#"{"t":"tap","x":0.5,"y":0.5,"n":2}"#, .tap(x: 0.5, y: 0.5, button: .left, count: 2)),
        (#"{"t":"press","x":0,"y":1}"#, .press(x: 0, y: 1)),
        (#"{"t":"drag","x":0.1,"y":0.2}"#, .drag(x: 0.1, y: 0.2)),
        (#"{"t":"release","x":0.3,"y":0.4}"#, .release(x: 0.3, y: 0.4)),
        (#"{"t":"scroll-at","x":0.5,"y":0.5,"dx":0,"dy":-40.5}"#, .scrollAt(x: 0.5, y: 0.5, dx: 0, dy: -40.5)),
        (#"{"t":"move","dx":3,"dy":-4}"#, .move(dx: 3, dy: -4)),
        (#"{"t":"scroll","dx":1,"dy":2}"#, .scroll(dx: 1, dy: 2)),
        (#"{"t":"click","b":"left","n":1}"#, .click(button: .left, count: 1)),
        (#"{"t":"click","b":"right"}"#, .click(button: .right, count: 1)),
        (#"{"t":"down","b":"left"}"#, .down(button: .left)),
        (#"{"t":"up"}"#, .up(button: .left)),
        (#"{"t":"key","k":"space"}"#, .key(.space)),
        (#"{"t":"key","k":"return"}"#, .key(.return)),
        (#"{"t":"media","k":"play"}"#, .media(.play)),
        (#"{"t":"media","k":"volume_up"}"#, .media(.volumeUp)),
        (#"{"t":"tap","x":0.5,"y":0.5,"extra":{"ignored":[1,2,3]}}"#, .tap(x: 0.5, y: 0.5, button: .left, count: 1)),
    ])
    func parsesValid(_ json: String, _ expected: Command) {
        #expect(Command.parse(json) == expected)
    }

    @Test(arguments: [
        "", " ", "null", "true", "42", #""tap""#, "[]", #"[{"t":"tap"}]"#, "{", "{}", #"{"t":null}"#,
        #"{"t":42}"#, #"{"t":"TAP","x":0.5,"y":0.5}"#, #"{"t":"nope"}"#, #"{"t":"open","app":"Terminal"}"#,
        #"{"t":"tap"}"#, #"{"t":"tap","x":0.5}"#, #"{"t":"tap","x":"0.5","y":"0.5"}"#,
        #"{"t":"tap","x":true,"y":false}"#, #"{"t":"tap","x":null,"y":0}"#, #"{"t":"tap","x":[0.5],"y":0.5}"#,
        #"{"t":"move","dx":1}"#, #"{"t":"move","dx":"1","dy":"2"}"#, #"{"t":"scroll-at","x":0.5,"y":0.5}"#,
        #"{"t":"key"}"#, #"{"t":"key","k":"Space"}"#, #"{"t":"key","k":"cmd"}"#, #"{"t":"key","k":"../etc"}"#,
        #"{"t":"key","k":"q"}"#, #"{"t":"key","k":49}"#, #"{"t":"media","k":"shutdown"}"#,
        #"{"t":"hello"}"#, #"{"t":"hello","token":12345}"#,
        #"{"t":"tap","x":1e999,"y":0.5}"#,
    ])
    func dropsMalformed(_ json: String) {
        #expect(Command.parse(json) == nil)
    }

    @Test func dropsOversized() {
        let pad = String(repeating: " ", count: Command.maxBytes)
        #expect(Command.parse(#"{"t":"key-frame"}"# + pad) == nil)
    }

    @Test func dropsOverlongToken() {
        #expect(Command.parse(#"{"t":"hello","token":""# + String(repeating: "a", count: 129) + #""}"#) == nil)
    }

    @Test(arguments: [
        (#"{"t":"tap","x":-5,"y":7}"#, 0.0, 1.0),
        (#"{"t":"tap","x":1.0000001,"y":-0.0}"#, 1.0, 0.0),
        (#"{"t":"tap","x":-1e300,"y":1e300}"#, 0.0, 1.0),
    ])
    func clampsPositions(_ json: String, _ x: Double, _ y: Double) {
        guard case let .tap(px, py, _, _)? = Command.parse(json) else { Issue.record("not parsed"); return }
        #expect(px == x && py == y)
    }

    @Test(arguments: [(-1e9, -2000.0), (1e9, 2000.0), (123.5, 123.5)])
    func clampsDeltas(_ v: Double, _ expected: Double) {
        guard case let .move(dx, dy)? = Command.parse(#"{"t":"move","dx":\#(v),"dy":\#(v)}"#)
        else { Issue.record("not parsed"); return }
        #expect(dx == expected && dy == expected)
    }

    @Test(arguments: [(0, 1), (1, 1), (2, 2), (3, 3), (4, 3), (99, 3), (-7, 1)])
    func clampsClickCount(_ n: Int, _ expected: Int) {
        guard case let .click(_, count)? = Command.parse(#"{"t":"click","n":\#(n)}"#) else { Issue.record("not parsed"); return }
        #expect(count == expected)
    }

    @Test func unknownButtonFallsBackToLeft() {
        #expect(Command.parse(#"{"t":"click","b":"middle"}"#) == .click(button: .left, count: 1))
    }

    @Test func unicodeIsHarmless() {
        #expect(Command.parse(#"{"t":"hello","token":"🙂é中\u0000"}"#) == .hello(token: "🙂é中\u{0}"))
        #expect(Command.parse(#"{"t":"key","k":"spаce"}"#) == nil)  // Cyrillic а
    }

    @Test func everyKeyNameParses() {
        for k in Keys.Key.allCases { #expect(Command.parse(#"{"t":"key","k":"\#(k.rawValue)"}"#) == .key(k)) }
        for m in Keys.Media.allCases { #expect(Command.parse(#"{"t":"media","k":"\#(m.rawValue)"}"#) == .media(m)) }
    }

    @Test func keycodesAreUniqueAndKnown() {
        let codes = Keys.Key.allCases.map(\.keyCode)
        #expect(Set(codes).count == codes.count)
        #expect(Keys.Key.space.keyCode == 49 && Keys.Key.escape.keyCode == 53)
        #expect(Keys.Media.play.code == 16)
    }

    /// Seeded fuzz: random bytes and random JSON-ish text. Must never crash, and
    /// anything accepted must be within bounds.
    @Test func fuzz() {
        var rng = SplitMix(seed: 2026)
        let fragments = [#"{"t":"#, #""tap""#, #""move""#, #""key""#, #","x":"#, #","y":"#, #","dx":"#, #","dy":"#,
                         "1e308", "-1e308", "0.5", "NaN", "Infinity", "null", "true", #""a""#, "}", "{", "[", "]",
                         #","k":"space""#, #","n":"#, "99999999999999999999", "\u{0}", "🙂", #"\u0000"#]
        for i in 0..<4000 {
            let text: String
            if i % 2 == 0 {
                text = String(decoding: (0..<Int(rng.next() % 80)).map { _ in UInt8(truncatingIfNeeded: rng.next()) }, as: UTF8.self)
            } else {
                text = (0..<Int(rng.next() % 12)).map { _ in fragments[Int(rng.next() % UInt64(fragments.count))] }.joined()
            }
            guard let c = Command.parse(text) else { continue }
            switch c {
            case let .tap(x, y, _, n): #expect((0...1).contains(x) && (0...1).contains(y) && (1...3).contains(n))
            case let .press(x, y), let .drag(x, y), let .release(x, y): #expect((0...1).contains(x) && (0...1).contains(y))
            case let .scrollAt(x, y, dx, dy):
                #expect((0...1).contains(x) && (0...1).contains(y) && abs(dx) <= 2000 && abs(dy) <= 2000)
            case let .move(dx, dy), let .scroll(dx, dy): #expect(abs(dx) <= 2000 && abs(dy) <= 2000)
            case let .click(_, n): #expect((1...3).contains(n))
            default: break
            }
        }
    }
}

/// Deterministic PRNG so a fuzz failure can be replayed.
struct SplitMix: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Bug 502: deep nesting crashed the parser (stack overflow) before auth.
@Suite struct NestingTests {
    @Test(arguments: [600, 1000, 3000])
    func deepObjectsAreRefusedWithoutParsing(depth: Int) {
        let s = String(repeating: #"{"a":"#, count: depth) + "1" + String(repeating: "}", count: depth)
        #expect(Command.parse(String(s.prefix(Command.maxBytes))) == nil)
    }

    @Test func deepArraysAreRefused() {
        #expect(Command.parse(String(repeating: "[", count: 2000) + String(repeating: "]", count: 2000)) == nil)
    }

    @Test(arguments: [
        (#"{"t":"key-frame"}"#, 1), (#"{"a":{"b":[1,[2]]}}"#, 4), (#"{"s":"{{{[[["}"#, 1),
        (#"{"s":"\"{{{"}"#, 1), (#"{"s":"\\"}"#, 1), ("", 0), ("}}}]]]", 0),
    ])
    func depthIgnoresBracketsInStrings(_ json: String, _ depth: Int) {
        #expect(Command.nestingDepth(Data(json.utf8)) == depth)
    }

    @Test func messagesUpToTheLimitStillParse() {
        let inner = String(repeating: #"{"x":"#, count: 7) + "1" + String(repeating: "}", count: 7)
        #expect(Command.parse(#"{"t":"key-frame","extra":\#(inner)}"#) == .keyFrame)
        let tooDeep = String(repeating: #"{"x":"#, count: 8) + "1" + String(repeating: "}", count: 8)
        #expect(Command.parse(#"{"t":"key-frame","extra":\#(tooDeep)}"#) == nil)
    }
}
