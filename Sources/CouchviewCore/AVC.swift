// Reading the avcC record VideoToolbox gives us. WebCodecs needs two things from it:
// the record itself (as `description`) and a codec string like "avc1.64002a"
// (profile, constraint flags, level — bytes 1, 2, 3 of the record).

public enum AVC {
    public static func codecString(avcC: [UInt8]) -> String? {
        guard avcC.count >= 7, avcC[0] == 1 else { return nil }
        return "avc1." + [avcC[1], avcC[2], avcC[3]].map(hex2).joined()
    }

    /// Bytes per NAL length prefix (1, 2 or 4). VideoToolbox uses 4.
    public static func nalLengthSize(avcC: [UInt8]) -> Int? {
        guard avcC.count >= 5, avcC[0] == 1 else { return nil }
        return Int(avcC[4] & 0x03) + 1
    }

    /// NAL unit types in an AVCC buffer — for tests and sanity checks. 5 = IDR slice.
    public static func nalTypes(avcc: [UInt8], lengthSize: Int = 4) -> [UInt8]? {
        var types: [UInt8] = []
        var i = 0
        while i < avcc.count {
            guard i + lengthSize <= avcc.count else { return nil }
            var n = 0
            for k in 0..<lengthSize { n = (n << 8) | Int(avcc[i + k]) }
            i += lengthSize
            guard n > 0, i + n <= avcc.count else { return nil }
            types.append(avcc[i] & 0x1F)
            i += n
        }
        return types
    }

    static func hex2(_ b: UInt8) -> String {
        let digits = Array("0123456789abcdef")
        return String([digits[Int(b >> 4)], digits[Int(b & 0x0F)]])
    }
}
