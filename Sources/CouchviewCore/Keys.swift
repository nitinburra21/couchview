// The only keys the phone may press. Keycodes are kVK_* physical positions (Carbon
// Events.h); media keys are NX_KEYTYPE_* codes because they are not key events at all
// (couchpad learned that in its note 307).

public enum Keys {
    public enum Key: String, Sendable, CaseIterable {
        case space, left, right, up, down, escape, `return`, tab, f, m, j, k, l

        public var keyCode: UInt16 {
            switch self {
            case .space: 49
            case .left: 123
            case .right: 124
            case .down: 125
            case .up: 126
            case .escape: 53
            case .return: 36
            case .tab: 48
            case .f: 3
            case .m: 46
            case .j: 38
            case .k: 40
            case .l: 37
            }
        }

        /// Arrow keys carry the fn + numeric-pad flags on a real keyboard; some apps
        /// only react to arrows that have them.
        public var isArrow: Bool { [.left, .right, .up, .down].contains(self) }
    }

    public enum Media: String, Sendable, CaseIterable {
        case play, next, previous, mute
        case volumeUp = "volume_up"
        case volumeDown = "volume_down"

        public var code: Int32 {
            switch self {
            case .volumeUp: 0
            case .volumeDown: 1
            case .mute: 7
            case .play: 16
            case .next: 17
            case .previous: 18
            }
        }
    }
}
