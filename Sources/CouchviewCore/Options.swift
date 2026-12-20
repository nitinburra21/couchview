// Command-line flags. Contract: notes/113-launch-contract.md

public struct Options: Sendable, Equatable {
    public var headless = false
    public var port = 47900
    public var testPattern = false
    public var devHTTP = false
    public var bitrateMbps = 20
    public var help = false

    public init() {}

    public static let usage = """
    usage: couchview [--headless] [--port N] [--test-pattern] [--dev-http] [--bitrate MBPS]

      (no flags)       run as a menu-bar app
      --headless       no UI; start now, print the URL and a QR code; Ctrl-C stops
      --port N         port to listen on (default 47900)
      --test-pattern   stream a synthetic picture and beep instead of the screen
      --dev-http       plain HTTP on 127.0.0.1 only, for desktop-browser testing
      --bitrate MBPS   video bitrate, 2–80 (default 20)
    """

    public enum ParseError: Error, Equatable, CustomStringConvertible {
        case unknown(String), missingValue(String), badValue(String, String)
        public var description: String {
            switch self {
            case .unknown(let f): "unknown option: \(f)"
            case .missingValue(let f): "\(f) needs a value"
            case .badValue(let f, let v): "bad value for \(f): \(v)"
            }
        }
    }

    public static func parse(_ args: [String]) throws(ParseError) -> Options {
        var o = Options()
        var i = 0
        func value(_ flag: String) throws(ParseError) -> String {
            i += 1
            guard i < args.count else { throw .missingValue(flag) }
            return args[i]
        }
        while i < args.count {
            let a = args[i]
            switch a {
            case "--headless": o.headless = true
            case "--test-pattern": o.testPattern = true
            case "--dev-http": o.devHTTP = true
            case "-h", "--help": o.help = true
            case "--port":
                let v = try value(a)
                guard let p = Int(v), (1024...65535).contains(p) else { throw .badValue(a, v) }
                o.port = p
            case "--bitrate":
                let v = try value(a)
                guard let b = Int(v), (2...80).contains(b) else { throw .badValue(a, v) }
                o.bitrateMbps = b
            default:
                // macOS passes -psn_… to apps launched from Finder on old systems, and
                // Xcode-style -NSDocumentRevisionsDebugMode; ignore Cocoa's own flags.
                if a.hasPrefix("-psn_") || a.hasPrefix("-NS") || a.hasPrefix("-Apple") {
                    if a.hasPrefix("-NS") || a.hasPrefix("-Apple") { i += 1 }
                } else {
                    throw .unknown(a)
                }
            }
            i += 1
        }
        return o
    }
}
