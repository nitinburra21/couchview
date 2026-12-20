// The local CA: structure, renewal rules, and — the part that matters — whether
// Apple's own trust engine accepts and refuses what it should.
// notes/307-certificate-lifecycle.md · notes/209-why-a-local-ca-with-swift-certificates.md
import Foundation
import SwiftASN1
import Testing
import X509
@testable import CouchviewCore

@Suite(.serialized) struct CertificateAuthorityTests {
    static let ca = try! LocalCA.makeCA()
    let host = "test-mac.local"

    @Test func caIsAConstrainedRoot() throws {
        let c = try Certificate(pemEncoded: Self.ca.certificate)
        #expect(c.subject == c.issuer)
        let bc = try #require(try c.extensions.basicConstraints)
        #expect(bc == .isCertificateAuthority(maxPathLength: 0))
        let nc = try #require(try c.extensions.nameConstraints)
        #expect(nc.permittedDNSDomains.contains("local"))
        #expect(nc.permittedIPRanges.count == 4)
        #expect(c.extensions.first { $0.oid == .X509ExtensionID.nameConstraints }?.critical == true)
        #expect(c.notValidAfter.timeIntervalSinceNow > 9 * 365 * 86_400)
    }

    @Test func serverCertNamesThisMacAndOnlyPrivateIPs() throws {
        let s = try LocalCA.issueServer(ca: Self.ca, dnsNames: [host, "localhost"],
                                        ipv4: ["192.168.1.20", "10.0.0.5", "8.8.8.8", "100.64.1.1", "172.32.0.1", "garbage"])
        let c = try Certificate(pemEncoded: s.certificate)
        let sans = try #require(try c.extensions.subjectAlternativeNames)
        var dns: [String] = [], ips: [[UInt8]] = []
        for n in sans {
            if case .dnsName(let d) = n { dns.append(d) }
            if case .ipAddress(let o) = n { ips.append(Array(o.bytes)) }
        }
        #expect(dns == [host, "localhost"])
        #expect(ips == [[192, 168, 1, 20], [10, 0, 0, 5]], "public, CGNAT and malformed addresses left out")
        let lifetime = c.notValidAfter.timeIntervalSince(c.notValidBefore)
        #expect(lifetime <= 398 * 86_400, "Apple's limit for TLS server certificates")
        #expect(try c.extensions.basicConstraints == .notCertificateAuthority)
    }

    @Test func renewalRules() throws {
        let now = Date()
        let s = try LocalCA.issueServer(ca: Self.ca, dnsNames: [host], ipv4: ["192.168.1.20"], now: now)
        #expect(!LocalCA.needsReissue(serverPEM: s.certificate, dnsNames: [host], ipv4: ["192.168.1.20"], now: now))
        #expect(!LocalCA.needsReissue(serverPEM: s.certificate, dnsNames: ["TEST-MAC.local"], ipv4: [], now: now), "case-insensitive")
        #expect(!LocalCA.needsReissue(serverPEM: s.certificate, dnsNames: [host], ipv4: ["8.8.8.8"], now: now), "public IPs never count")
        #expect(LocalCA.needsReissue(serverPEM: s.certificate, dnsNames: [host], ipv4: ["192.168.1.21"], now: now), "new IP")
        #expect(LocalCA.needsReissue(serverPEM: s.certificate, dnsNames: ["renamed.local"], ipv4: [], now: now), "renamed Mac")
        #expect(LocalCA.needsReissue(serverPEM: s.certificate, dnsNames: [host], ipv4: [], now: now.addingTimeInterval(370 * 86_400)), "expiring")
        #expect(LocalCA.needsReissue(serverPEM: s.certificate, dnsNames: [host], ipv4: [], now: now.addingTimeInterval(-7200)), "not yet valid")
        #expect(LocalCA.needsReissue(serverPEM: "not a pem", dnsNames: [host], ipv4: [], now: now))
        #expect(LocalCA.needsReissue(serverPEM: "", dnsNames: [], ipv4: [], now: now))
    }

    @Test func fingerprintAndDER() throws {
        let fp = try LocalCA.fingerprintSHA256(pem: Self.ca.certificate)
        #expect(fp.count == 32 * 3 - 1)
        #expect(fp.allSatisfy { $0 == ":" || $0.isHexDigit })
        let der = try LocalCA.derBytes(pem: Self.ca.certificate)
        #expect(der.first == 0x30)   // an ASN.1 SEQUENCE
        #expect(throws: (any Error).self) { try LocalCA.fingerprintSHA256(pem: "-----BEGIN CERTIFICATE-----\nAAAA\n-----END CERTIFICATE-----") }
    }

    @Test(arguments: [
        ("192.168.0.1", true), ("192.168.255.255", true), ("10.1.2.3", true), ("172.16.0.1", true), ("172.31.255.1", true),
        ("172.32.0.1", false), ("172.15.0.1", false), ("8.8.8.8", false), ("100.64.0.1", false), ("127.0.0.1", false),
        ("169.254.1.1", false),
    ])
    func privateRanges(_ ip: String, _ isPrivate: Bool) {
        #expect(LocalCA.isPrivate(LocalCA.parseIPv4(ip)!) == isPrivate)
    }

    @Test(arguments: ["", "1.2.3", "1.2.3.4.5", "256.1.1.1", "a.b.c.d", "1..2.3", " 1.2.3.4", "1.2.3.-4", "01234.1.1.1", "١.٢.٣.٤"])
    func rejectsBadIPv4(_ s: String) {
        #expect(LocalCA.parseIPv4(s) == nil)
    }

    // MARK: Apple's trust engine — the same one iOS uses

    func verify(_ server: PEMPair, host: String) throws -> Bool {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("couchview-ca-\(UUID())")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Self.ca.certificate.write(to: dir.appendingPathComponent("ca.pem"), atomically: true, encoding: .utf8)
        try server.certificate.write(to: dir.appendingPathComponent("leaf.pem"), atomically: true, encoding: .utf8)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        p.arguments = ["verify-cert", "-c", dir.appendingPathComponent("leaf.pem").path,
                       "-r", dir.appendingPathComponent("ca.pem").path, "-p", "ssl", "-s", host, "-q"]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        p.waitUntilExit()
        return p.terminationStatus == 0
    }

    @Test func appleTrustsTheLocalName() throws {
        let s = try LocalCA.issueServer(ca: Self.ca, dnsNames: [host, "localhost"], ipv4: ["192.168.1.20"])
        #expect(try verify(s, host: host))
    }

    @Test func appleRefusesAWrongName() throws {
        let s = try LocalCA.issueServer(ca: Self.ca, dnsNames: [host], ipv4: [])
        #expect(try !verify(s, host: "other-mac.local"))
    }

    /// The safety catch: even a certificate the CA *itself* issues for a real
    /// website is refused, because the name constraint says .local only.
    @Test func appleRefusesARealWebsiteEvenFromOurCA() throws {
        let s = try LocalCA.issueServer(ca: Self.ca, dnsNames: ["www.apple.com"], ipv4: [])
        #expect(try !verify(s, host: "www.apple.com"))
    }

    @Test func appleRefusesALeafFromAnotherCA() throws {
        let other = try LocalCA.makeCA()
        let s = try LocalCA.issueServer(ca: other, dnsNames: [host], ipv4: [])
        #expect(try !verify(s, host: host))
    }
}
