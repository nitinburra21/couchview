// Posting real mouse and key events. The only file that creates CGEvents.
// Why CGEvent: notes/212-why-cgevent-from-swift.md. Nothing here works until
// Accessibility is granted, and macOS drops the events silently when it isn't
// (notes/211-two-macos-permissions.md).

import AppKit
import CoreGraphics
import CouchviewCore
import Foundation

/// What a viewer needs. Tests could pass a recorder instead.
protocol InputSink: Sendable {
    func apply(_ command: Command)
    func releaseAll()
}

/// For end-to-end tests: prints each command instead of touching the real Mac.
/// Chosen with COUCHVIEW_RECORD_INPUT=1 — never on by accident, never in the panel.
final class RecordingInjector: InputSink, @unchecked Sendable {
    func apply(_ command: Command) { print("input: \(command)") }
    func releaseAll() { print("input: releaseAll") }
}

/// A lock, not an actor: calls arrive in order from one viewer's reader loop, and
/// the lock only matters for the moment when a replaced viewer is still winding down.
final class QuartzInjector: InputSink, @unchecked Sendable {
    private let lock = NSLock()
    private var held: Set<MouseButton> = []
    private let source = CGEventSource(stateID: .hidSystemState)

    func apply(_ command: Command) {
        lock.lock(); defer { lock.unlock() }
        switch command {
        case .hello, .keyFrame:
            break
        case let .tap(x, y, button, count):
            let p = point(x, y)
            moveTo(p)
            mouse(button, down: true, at: p, clickState: count)
            mouse(button, down: false, at: p, clickState: count)
        case let .press(x, y):
            let p = point(x, y)
            moveTo(p)
            if !held.contains(.left) { mouse(.left, down: true, at: p); held.insert(.left) }
        case let .drag(x, y):
            moveTo(point(x, y))
        case let .release(x, y):
            let p = point(x, y)
            moveTo(p)
            if held.contains(.left) { mouse(.left, down: false, at: p); held.remove(.left) }
        case let .scrollAt(x, y, dx, dy):
            let p = point(x, y)
            if distance(current, p) > 0.5 { moveTo(p) }
            scroll(dx, dy)
        case let .move(dx, dy):
            let cur = current
            let target = Geometry.clampToScreens(
                target: Point(x: cur.x + dx, y: cur.y + dy), current: Point(x: cur.x, y: cur.y), screens: screens)
            moveTo(CGPoint(x: target.x, y: target.y), dx: dx, dy: dy)
        case let .click(button, count):
            let p = current
            mouse(button, down: true, at: p, clickState: count)
            mouse(button, down: false, at: p, clickState: count)
        case let .down(button):
            if !held.contains(button) { mouse(button, down: true, at: current); held.insert(button) }
        case let .up(button):
            if held.contains(button) { mouse(button, down: false, at: current); held.remove(button) }
        case let .scroll(dx, dy):
            scroll(dx, dy)
        case let .key(k):
            key(k)
        case let .media(m):
            media(m)
        }
    }

    /// Lift anything still held. Called at every session end (notes/304-pairing-and-auth.md).
    func releaseAll() {
        lock.lock(); defer { lock.unlock() }
        for b in held { mouse(b, down: false, at: current) }
        held.removeAll()
    }

    // MARK: pointer

    private var mainDisplay: Rect {
        let b = CGDisplayBounds(CGMainDisplayID())
        return Rect(x: b.origin.x, y: b.origin.y, width: b.width, height: b.height)
    }

    private var screens: [Rect] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(16, &ids, &count) == .success else { return [] }
        return ids.prefix(Int(count)).map {
            let b = CGDisplayBounds($0)
            return Rect(x: b.origin.x, y: b.origin.y, width: b.width, height: b.height)
        }
    }

    private var current: CGPoint { CGEvent(source: nil)?.location ?? .zero }

    private func point(_ fx: Double, _ fy: Double) -> CGPoint {
        let p = Geometry.point(fx: fx, fy: fy, in: mainDisplay)
        return CGPoint(x: p.x, y: p.y)
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> Double { hypot(a.x - b.x, a.y - b.y) }

    /// Moving with a button held is a *different event type*; send plain MouseMoved
    /// during a drag and the app never sees the drag.
    private func moveTo(_ p: CGPoint, dx: Double? = nil, dy: Double? = nil) {
        let (type, button): (CGEventType, CGMouseButton) =
            held.contains(.left) ? (.leftMouseDragged, .left)
            : held.contains(.right) ? (.rightMouseDragged, .right)
            : (.mouseMoved, .left)
        guard let e = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: p, mouseButton: button)
        else { return }
        let cur = current
        e.setIntegerValueField(.mouseEventDeltaX, value: Int64((dx ?? (p.x - cur.x)).rounded()))
        e.setIntegerValueField(.mouseEventDeltaY, value: Int64((dy ?? (p.y - cur.y)).rounded()))
        e.post(tap: .cghidEventTap)
    }

    private func mouse(_ b: MouseButton, down: Bool, at p: CGPoint, clickState: Int = 1) {
        let type: CGEventType = switch (b, down) {
        case (.left, true): .leftMouseDown
        case (.left, false): .leftMouseUp
        case (.right, true): .rightMouseDown
        case (.right, false): .rightMouseUp
        }
        guard let e = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: p,
                              mouseButton: b == .left ? .left : .right)
        else { return }
        // macOS does not infer double-clicks from timing; the event says so itself.
        e.setIntegerValueField(.mouseEventClickState, value: Int64(clickState))
        e.post(tap: .cghidEventTap)
    }

    private func scroll(_ dx: Double, _ dy: Double) {
        // Pixel units scroll smoothly; line units jump. wheel1 is vertical.
        guard let e = CGEvent(scrollWheelEvent2Source: source, units: .pixel, wheelCount: 2,
                              wheel1: Int32(dy.rounded()), wheel2: Int32(dx.rounded()), wheel3: 0)
        else { return }
        e.post(tap: .cghidEventTap)
    }

    // MARK: keys

    private func key(_ k: Keys.Key) {
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: source, virtualKey: k.keyCode, keyDown: down) else { continue }
            if k.isArrow { e.flags = [.maskSecondaryFn, .maskNumericPad] } else { e.flags = [] }
            e.post(tap: .cghidEventTap)
        }
    }

    /// Media keys are NSEvents of type systemDefined, subtype 8 (NX_SUBTYPE_AUX_CONTROL_BUTTONS).
    private func media(_ m: Keys.Media) {
        for down in [true, false] {
            let state = down ? 0xA : 0xB
            let data1 = (Int(m.code) << 16) | (state << 8)
            let e = NSEvent.otherEvent(
                with: .systemDefined, location: .zero,
                modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(state << 8)),
                timestamp: 0, windowNumber: 0, context: nil, subtype: 8, data1: data1, data2: -1)
            e?.cgEvent?.post(tap: .cghidEventTap)
        }
    }
}
