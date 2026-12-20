// couchview's own tiny certificate authority. Why it exists:
// notes/207-secure-context-forces-https-on-the-lan.md. How it lives and renews:
// notes/307-certificate-lifecycle.md.

import Crypto
import Foundation
import SwiftASN1
import X509

public struct PEMPair: Sendable, Equatable {
    public var certificate: String
    public var privateKey: String
    public init(certificate: String, privateKey: String) {
        self.certificate = certificate
        self.privateKey = privateKey
    }
}

public enum LocalCA {
    public static let caLifetime: TimeInterval = 10 * 365 * 86_400
    /// Apple rejects TLS server certificates valid for more than 398 days.
    public static let serverLifetime: TimeInterval = 397 * 86_400
    public static let renewBefore: TimeInterval = 30 * 86_400

    /// The only IPv4 ranges the CA may vouch for. Anything else in a SAN would make
    /// Apple reject the whole certificate.
    public static let privateRanges: [(base: [UInt8], mask: [UInt8])] = [
        ([10, 0, 0, 0], [255, 0, 0, 0]),
        ([172, 16, 0, 0], [255, 240, 0, 0]),
        ([192, 168, 0, 0], [255, 255, 0, 0]),
    ]

    public static func makeCA(now: Date = Date()) throws -> PEMPair {
        let key = P256.Signing.PrivateKey()
        let name = try DistinguishedName {
            CommonName("couchview local CA")
            OrganizationName("couchview")
        }
        let cert = try Certificate(
            version: .v3,
            serialNumber: .init(),
            publicKey: .init(key.publicKey),
            notValidBefore: now.addingTimeInterval(-3600),
            notValidAfter: now.addingTimeInterval(caLifetime),
            issuer: name,
            subject: name,
            signatureAlgorithm: .ecdsaWithSHA256,
            extensions: try Certificate.Extensions {
                Critical(BasicConstraints.isCertificateAuthority(maxPathLength: 0))
                Critical(KeyUsage(keyCertSign: true, cRLSign: true))
                // The safety catch: this root can only ever vouch for .local names and
                // private addresses — never for a real website.
                Critical(NameConstraints(
                    permittedDNSDomains: ["local", "localhost"],
                    permittedIPRanges: privateRanges.map { octets($0.base + $0.mask) }
                        + [octets([127, 0, 0, 0, 255, 0, 0, 0])]
                ))
                SubjectKeyIdentifier(hash: Certificate.PublicKey(key.publicKey))
            },
            issuerPrivateKey: .init(key)
        )
        return PEMPair(
            certificate: try cert.serializeAsPEM().pemString,
            privateKey: key.pemRepresentation
        )
    }

    public static func issueServer(
        ca: PEMPair, dnsNames: [String], ipv4: [String], now: Date = Date()
    ) throws -> PEMPair {
        let caCert = try Certificate(pemEncoded: ca.certificate)
        let caKey = try P256.Signing.PrivateKey(pemRepresentation: ca.privateKey)
        let key = P256.Signing.PrivateKey()
        var sans: [GeneralName] = dnsNames.map { .dnsName($0) }
        for ip in ipv4 {
            if let b = parseIPv4(ip), isPrivate(b) || b[0] == 127 { sans.append(.ipAddress(octets(b))) }
        }
        let cert = try Certificate(
            version: .v3,
            serialNumber: .init(),
            publicKey: .init(key.publicKey),
            notValidBefore: now.addingTimeInterval(-3600),
            notValidAfter: now.addingTimeInterval(serverLifetime),
            issuer: caCert.subject,
            subject: try DistinguishedName { CommonName(dnsNames.first ?? "couchview") },
            signatureAlgorithm: .ecdsaWithSHA256,
            extensions: try Certificate.Extensions {
                Critical(BasicConstraints.notCertificateAuthority)
                Critical(KeyUsage(digitalSignature: true))
                try ExtendedKeyUsage([.serverAuth])
                SubjectAlternativeNames(sans)
                if let ski = try caCert.extensions.subjectKeyIdentifier {
                    AuthorityKeyIdentifier(keyIdentifier: ski.keyIdentifier)
                }
            },
            issuerPrivateKey: .init(caKey)
        )
        return PEMPair(
            certificate: try cert.serializeAsPEM().pemString,
            privateKey: key.pemRepresentation
        )
    }

    /// Re-issue when the certificate is unreadable, expiring soon, or no longer names
    /// this Mac (renamed, or moved to a network that gave it another IP).
    public static func needsReissue(serverPEM: String, dnsNames: [String], ipv4: [String], now: Date = Date()) -> Bool {
        guard let cert = try? Certificate(pemEncoded: serverPEM),
              let sans = try? cert.extensions.subjectAlternativeNames
        else { return true }
        if cert.notValidAfter.timeIntervalSince(now) < renewBefore || cert.notValidBefore > now { return true }
        var names = Set<String>(), ips = Set<[UInt8]>()
        for n in sans {
            switch n {
            case .dnsName(let d): names.insert(d.lowercased())
            case .ipAddress(let o): ips.insert(Array(o.bytes))
            default: break
            }
        }
        if dnsNames.contains(where: { !names.contains($0.lowercased()) }) { return true }
        for ip in ipv4 {
            if let b = parseIPv4(ip), isPrivate(b), !ips.contains(b) { return true }
        }
        return false
    }

    public static func derBytes(pem: String) throws -> [UInt8] {
        let cert = try Certificate(pemEncoded: pem)
        var s = DER.Serializer()
        try s.serialize(cert)
        return s.serializedBytes
    }

    /// "AB:CD:…" — the form iOS shows under Settings → General → About → Certificate Trust Settings → (profile) → More Details.
    public static func fingerprintSHA256(pem: String) throws -> String {
        let digest = SHA256.hash(data: try derBytes(pem: pem))
        return digest.map { String(format: "%02X", $0) }.joined(separator: ":")
    }

    public static func parseIPv4(_ s: String) -> [UInt8]? {
        let parts = s.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return nil }
        var out: [UInt8] = []
        for p in parts {
            guard !p.isEmpty, p.count <= 3, p.allSatisfy(\.isASCII), let v = UInt8(p) else { return nil }
            out.append(v)
        }
        return out
    }

    public static func isPrivate(_ b: [UInt8]) -> Bool {
        guard b.count == 4 else { return false }
        return privateRanges.contains { r in (0..<4).allSatisfy { b[$0] & r.mask[$0] == r.base[$0] } }
    }

    static func octets(_ b: [UInt8]) -> ASN1OctetString { ASN1OctetString(contentBytes: ArraySlice(b)) }
}
