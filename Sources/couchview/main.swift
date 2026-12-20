// Entry point: the menu-bar app, or --headless for Terminal. notes/113-launch-contract.md

import CouchviewCore
import Foundation

// Line-buffered stdout, so --headless output shows up at once even when piped.
setvbuf(stdout, nil, _IOLBF, 0)

let options: Options
do {
    options = try Options.parse(Array(CommandLine.arguments.dropFirst()))
} catch {
    FileHandle.standardError.write(Data("couchview: \(error)\n\n\(Options.usage)\n".utf8))
    exit(2)
}
if options.help {
    print(Options.usage)
    exit(0)
}

if options.headless {
    Headless.run(options)
} else {
    MainActor.assumeIsolated { Launch.options = options }
    CouchviewApp.main()
}

enum Headless {
    /// exit() from a Swift-concurrency thread can hang in atexit handlers while the
    /// main thread sits in dispatchMain(); leave from the main queue instead.
    static func leave(_ code: Int32) {
        fflush(stdout)
        fflush(stderr)
        DispatchQueue.main.async { exit(code) }
    }

    static func run(_ options: Options) -> Never {
        let controller = Controller(options: options)
        signal(SIGINT, SIG_IGN)
        signal(SIGTERM, SIG_IGN)
        var sources: [DispatchSourceSignal] = []
        for sig in [SIGINT, SIGTERM] {
            let s = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            s.setEventHandler {
                Task {
                    await controller.stop()
                    print("\ncouchview: stopped")
                    leave(0)
                }
            }
            s.resume()
            sources.append(s)
        }
        Task {
            if !options.testPattern && !System.canRecordScreen {
                FileHandle.standardError.write(Data("""
                couchview: Screen Recording is not allowed for this terminal app.
                  Allow it in System Settings → Privacy & Security → Screen Recording,
                  or try --test-pattern, which needs no permission.

                """.utf8))
            }
            if !System.canPostEvents {
                FileHandle.standardError.write(Data(
                    "couchview: note — Accessibility is not allowed, so touches will be ignored.\n".utf8))
            }
            do {
                let url = try await controller.start()
                print(System.qrText(url))
                print("couchview: streaming \(options.testPattern ? "a test pattern" : "the screen") at \(url)")
                if !options.devHTTP, let fp = Certificates.fingerprint {
                    print("couchview: CA \(Certificates.cerURL.path)\n           SHA-256 \(fp)")
                }
                print("couchview: Ctrl-C to stop")
            } catch let e as StartError {
                FileHandle.standardError.write(Data("couchview: \(e)\n".utf8))
                if case .port = e { leave(2) } else { leave(1) }
            } catch {
                FileHandle.standardError.write(Data("couchview: \(error)\n".utf8))
                leave(1)
            }
        }
        withExtendedLifetime(sources) { dispatchMain() }
    }
}
