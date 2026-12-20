// One viewer's outgoing queue, and the rule that keeps latency bounded:
// when the network can't keep up, drop to a keyframe. notes/305-backpressure-and-keyframes.md

import Foundation

public enum Outgoing: Sendable, Equatable {
    case text(String)
    case config([UInt8])
    case video([UInt8], key: Bool)
    case audio([UInt8], millis: Double)
    /// Send `bye{reason}` and close. Never dropped; nothing is sent after it.
    case bye(String)
}

/// The pure policy. Not thread-safe — `Mailbox` wraps it in a lock.
public struct SendQueue: Sendable {
    public var maxVideoFrames = 6
    public var maxVideoBytes = 3_000_000
    public var maxAudioMillis = 500.0

    public private(set) var items: [Outgoing] = []
    /// A new viewer has no reference frame, so it starts needing a keyframe.
    public private(set) var needKey = true
    public private(set) var droppedVideo = 0
    public private(set) var closed = false

    public init() {}

    var videoCount: Int { items.reduce(0) { if case .video = $1 { $0 + 1 } else { $0 } } }
    var videoBytes: Int { items.reduce(0) { if case .video(let b, _) = $1 { $0 + b.count } else { $0 } } }
    var audioMillis: Double { items.reduce(0) { if case .audio(_, let ms) = $1 { $0 + ms } else { $0 } } }

    /// Queue an item. Returns true when the encoder should be asked for a keyframe.
    public mutating func push(_ item: Outgoing) -> Bool {
        guard !closed else { return false }
        switch item {
        case .video(_, let key):
            if needKey && !key {
                droppedVideo += 1       // useless without the frames before it
                return false
            }
            if key { needKey = false }
            items.append(item)
            if videoCount > maxVideoFrames || (videoCount > 1 && videoBytes > maxVideoBytes) {
                return overflow()
            }
            return false
        case .audio:
            items.append(item)
            while audioMillis > maxAudioMillis, let i = items.firstIndex(where: { if case .audio = $0 { true } else { false } }) {
                items.remove(at: i)
            }
            return false
        case .bye:
            items.append(item)
            closed = true
            return false
        case .text, .config:
            items.append(item)
            return false
        }
    }

    /// The network is behind. Keep the newest frame only if it is a keyframe (it is a
    /// clean restart point); otherwise drop all video and wait for a fresh one.
    mutating func overflow() -> Bool {
        var keepLast = false
        if case .video(_, true)? = items.last { keepLast = true }
        let lastIndex = items.count - 1
        var kept: [Outgoing] = []
        for (i, item) in items.enumerated() {
            if case .video = item, !(keepLast && i == lastIndex) {
                droppedVideo += 1
                continue
            }
            kept.append(item)
        }
        items = kept
        if keepLast { return false }
        needKey = true
        return true
    }

    public mutating func pop() -> Outgoing? {
        items.isEmpty ? nil : items.removeFirst()
    }
}

/// Thread-safe wrapper. `push` is synchronous so the encoder callback can call it
/// directly and frames keep their order (an actor would need a Task per frame, and
/// Tasks are not ordered). notes/306-concurrency-model.md
public final class Mailbox: @unchecked Sendable {
    private let lock = NSLock()
    private var queue = SendQueue()
    private var waiter: CheckedContinuation<Outgoing?, Never>?
    private var finished = false

    public init() {}

    @discardableResult
    public func push(_ item: Outgoing) -> Bool {
        lock.lock()
        if finished { lock.unlock(); return false }
        let wantKey = queue.push(item)
        if let w = waiter, let next = queue.pop() {
            waiter = nil
            lock.unlock()
            w.resume(returning: next)
        } else {
            lock.unlock()
        }
        return wantKey
    }

    /// The next item, waiting if there is none; nil once the mailbox is finished.
    public func next() async -> Outgoing? {
        await withCheckedContinuation { (c: CheckedContinuation<Outgoing?, Never>) in
            lock.lock()
            if let item = queue.pop() {
                lock.unlock(); c.resume(returning: item)
            } else if finished || queue.closed {
                lock.unlock(); c.resume(returning: nil)
            } else {
                waiter = c; lock.unlock()
            }
        }
    }

    /// Stop everything: wake the sender with nil, refuse further pushes.
    public func finish() {
        lock.lock()
        finished = true
        let w = waiter
        waiter = nil
        lock.unlock()
        w?.resume(returning: nil)
    }

    public var droppedVideo: Int {
        lock.lock(); defer { lock.unlock() }
        return queue.droppedVideo
    }
}
