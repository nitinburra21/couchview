// Everything the phone can ask for, and the only way to build it: `Command.parse`.
// Contract: notes/112-wire-protocol.md. Rule: drop, don't crash — any message that
// isn't exactly right becomes `nil`, and the caller ignores it.
import Foundation

public enum MouseButton: String, Sendable, Equatable {
    case left, right
}

public enum Command: Sendable, Equatable {
    case hello(token: String)
    case keyFrame
    // Direct touch: positions are fractions (0–1) of the picture.
    case tap(x: Double, y: Double, button: MouseButton, count: Int)
    case press(x: Double, y: Double)
    case drag(x: Double, y: Double)
    case release(x: Double, y: Double)
    case scrollAt(x: Double, y: Double, dx: Double, dy: Double)
    // Trackpad: couchpad's own message names, so gestures.js is used unchanged.
    case move(dx: Double, dy: Double)
    case click(button: MouseButton, count: Int)
    case down(button: MouseButton)
    case up(button: MouseButton)
    case scroll(dx: Double, dy: Double)
    // Keys come from a fixed list; the phone can't name anything else.
    case key(Keys.Key)
    case media(Keys.Media)

    public static let maxBytes = 4096
    public static let maxDelta = 2000.0
    /// Our messages are flat objects. Anything nested deeper is hostile: a 3.6 KB
    /// message of 600 nested objects overflowed the parser's stack and killed the
    /// whole app — before the token was even checked (notes/502-...).
    public static let maxDepth = 8

    public static func parse(_ text: String) -> Command? {
        let bytes = Data(text.utf8)
        guard bytes.count <= maxBytes,
              nestingDepth(bytes) <= maxDepth,
              let object = try? JSONSerialization.jsonObject(with: bytes),
              let m = object as? [String: Any],
              let type = m["t"] as? String
        else { return nil }

        switch type {
        case "hello":
            guard let token = m["token"] as? String, token.utf8.count <= 128 else { return nil }
            return .hello(token: token)
        case "key-frame":
            return .keyFrame
        case "tap":
            guard let (x, y) = point(m) else { return nil }
            return .tap(x: x, y: y, button: button(m) ?? .left, count: count(m))
        case "press":
            return point(m).map { .press(x: $0.0, y: $0.1) }
        case "drag":
            return point(m).map { .drag(x: $0.0, y: $0.1) }
        case "release":
            return point(m).map { .release(x: $0.0, y: $0.1) }
        case "scroll-at":
            guard let (x, y) = point(m), let (dx, dy) = delta(m) else { return nil }
            return .scrollAt(x: x, y: y, dx: dx, dy: dy)
        case "move":
            return delta(m).map { .move(dx: $0.0, dy: $0.1) }
        case "scroll":
            return delta(m).map { .scroll(dx: $0.0, dy: $0.1) }
        case "click":
            return .click(button: button(m) ?? .left, count: count(m))
        case "down":
            return .down(button: button(m) ?? .left)
        case "up":
            return .up(button: button(m) ?? .left)
        case "key":
            guard let name = m["k"] as? String, let key = Keys.Key(rawValue: name) else { return nil }
            return .key(key)
        case "media":
            guard let name = m["k"] as? String, let media = Keys.Media(rawValue: name) else { return nil }
            return .media(media)
        default:
            return nil
        }
    }

    /// How deeply `{`/`[` nest, ignoring brackets inside strings. One linear pass, no
    /// recursion — so it can't itself be the thing that overflows.
    static func nestingDepth(_ bytes: Data) -> Int {
        var depth = 0, deepest = 0
        var inString = false, escaped = false
        for b in bytes {
            if inString {
                if escaped { escaped = false }
                else if b == UInt8(ascii: "\\") { escaped = true }
                else if b == UInt8(ascii: "\"") { inString = false }
                continue
            }
            switch b {
            case UInt8(ascii: "\""): inString = true
            case UInt8(ascii: "{"), UInt8(ascii: "["):
                depth += 1
                deepest = max(deepest, depth)
            case UInt8(ascii: "}"), UInt8(ascii: "]"): depth -= 1
            default: break
            }
        }
        return deepest
    }

    /// A JSON number that is really a number: not a bool (NSNumber bridges both), not NaN/∞.
    static func number(_ value: Any?) -> Double? {
        guard let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() else { return nil }
        let d = n.doubleValue
        return d.isFinite ? d : nil
    }

    static func point(_ m: [String: Any]) -> (Double, Double)? {
        guard let x = number(m["x"]), let y = number(m["y"]) else { return nil }
        return (clamp(x, 0, 1), clamp(y, 0, 1))
    }

    static func delta(_ m: [String: Any]) -> (Double, Double)? {
        guard let dx = number(m["dx"]), let dy = number(m["dy"]) else { return nil }
        return (clamp(dx, -maxDelta, maxDelta), clamp(dy, -maxDelta, maxDelta))
    }

    static func button(_ m: [String: Any]) -> MouseButton? {
        (m["b"] as? String).flatMap(MouseButton.init(rawValue:))
    }

    static func count(_ m: [String: Any]) -> Int {
        guard let n = number(m["n"]) else { return 1 }
        return Int(clamp(n.rounded(), 1, 3))
    }
}

@inline(__always)
func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { min(max(v, lo), hi) }
