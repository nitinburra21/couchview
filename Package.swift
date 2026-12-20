// swift-tools-version:6.0
// couchview — the Mac screen on your iPhone. Why this shape: notes/300-module-layout.md
import PackageDescription

let package = Package(
    name: "couchview",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.5.0"),
        // Pinned: swift-websocket 1.6 does not compile with the Command Line Tools'
        // Swift 6.2 (Span.bytes availability). See notes/404-pinned-websocket-versions.md
        .package(url: "https://github.com/hummingbird-project/hummingbird-websocket.git", .upToNextMinor(from: "2.6.0")),
        .package(url: "https://github.com/hummingbird-project/swift-websocket.git", "1.3.1"..<"1.6.0"),
        .package(url: "https://github.com/apple/swift-certificates.git", from: "1.5.0"),
        .package(url: "https://github.com/apple/swift-crypto.git", "3.0.0"..<"5.0.0"),
        .package(url: "https://github.com/apple/swift-asn1.git", from: "1.1.0"),
    ],
    targets: [
        .target(
            name: "CouchviewCore",
            dependencies: [
                .product(name: "X509", package: "swift-certificates"),
                .product(name: "Crypto", package: "swift-crypto"),
                .product(name: "SwiftASN1", package: "swift-asn1"),
            ]
        ),
        .executableTarget(
            name: "couchview",
            dependencies: [
                "CouchviewCore",
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "HummingbirdCore", package: "hummingbird"),
                .product(name: "HummingbirdTLS", package: "hummingbird"),
                .product(name: "HummingbirdWebSocket", package: "hummingbird-websocket"),
            ]
        ),
        .testTarget(name: "CouchviewCoreTests", dependencies: ["CouchviewCore"]),
    ]
)
