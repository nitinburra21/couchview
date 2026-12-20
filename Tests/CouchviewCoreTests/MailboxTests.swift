// The drop-to-keyframe policy and the thread-safe mailbox around it.
// notes/305-backpressure-and-keyframes.md · notes/306-concurrency-model.md
import Foundation
import Testing
@testable import CouchviewCore

@Suite struct SendQueueTests {
    func key(_ n: Int = 100) -> Outgoing { .video([UInt8](repeating: 1, count: n), key: true) }
    func delta(_ n: Int = 100) -> Outgoing { .video([UInt8](repeating: 2, count: n), key: false) }

    @Test func aNewViewerNeedsAKeyframeFirst() {
        var q = SendQueue()
        #expect(q.push(delta()) == false)
        #expect(q.items.isEmpty && q.droppedVideo == 1)
        _ = q.push(key())
        _ = q.push(delta())
        #expect(q.items.count == 2 && !q.needKey)
    }

    @Test func withinLimitsNothingIsDropped() {
        var q = SendQueue()
        _ = q.push(key())
        for _ in 0..<5 { #expect(q.push(delta()) == false) }
        #expect(q.videoCount == 6 && q.droppedVideo == 0)
    }

    @Test func theSeventhQueuedFrameDropsAllVideoAndAsksForAKeyframe() {
        var q = SendQueue()
        _ = q.push(.text("welcome"))
        _ = q.push(.config([1]))
        _ = q.push(key())
        for _ in 0..<5 { _ = q.push(delta()) }
        #expect(q.push(delta()) == true)
        #expect(q.videoCount == 0 && q.needKey && q.droppedVideo == 7)
        #expect(q.items == [.text("welcome"), .config([1])], "text and config survive")
        #expect(q.push(delta()) == false && q.videoCount == 0, "deltas dropped until the keyframe")
        _ = q.push(key())
        #expect(q.videoCount == 1 && !q.needKey)
    }

    @Test func anOverflowingKeyframeIsKeptAsTheRestartPoint() {
        var q = SendQueue()
        _ = q.push(key())
        for _ in 0..<5 { _ = q.push(delta()) }
        #expect(q.push(key()) == false)
        #expect(q.videoCount == 1 && !q.needKey)
        #expect(q.items.last == key())
    }

    @Test func byteLimitCountsToo() {
        var q = SendQueue()
        q.maxVideoBytes = 1000
        _ = q.push(key(600))
        #expect(q.push(delta(600)) == true)
        #expect(q.videoCount == 0)
    }

    @Test func oneHugeKeyframeAloneIsNotAnOverflow() {
        var q = SendQueue()
        q.maxVideoBytes = 1000
        #expect(q.push(key(5000)) == false)
        #expect(q.videoCount == 1)
    }

    @Test func audioIsTrimmedToItsNewest500ms() {
        var q = SendQueue()
        for i in 0..<100 { _ = q.push(.audio([UInt8(i)], millis: 10)) }
        #expect(q.audioMillis == 500)
        #expect(q.items.first == .audio([50], millis: 10))
    }

    @Test func byeIsLastAndClosesTheQueue() {
        var q = SendQueue()
        _ = q.push(key())
        _ = q.push(.bye("replaced"))
        _ = q.push(key())
        _ = q.push(.text("late"))
        #expect(q.items == [key(), .bye("replaced")] && q.closed)
    }

    @Test func popIsFIFO() {
        var q = SendQueue()
        _ = q.push(.text("a")); _ = q.push(key()); _ = q.push(.audio([1], millis: 10))
        #expect(q.pop() == .text("a")); #expect(q.pop() == key()); #expect(q.pop() == .audio([1], millis: 10))
        #expect(q.pop() == nil)
    }

    /// Randomised: whatever arrives, the queue never holds more than the limits allow,
    /// and every video sequence it hands out starts with a keyframe.
    @Test(arguments: [1, 2, 3, 4, 5, 6, 7, 8])
    func invariantsUnderRandomTraffic(seed: Int) {
        var rng = SplitMix(seed: UInt64(seed))
        var q = SendQueue()
        var lastOutWasGap = true   // start: need a key
        for _ in 0..<5000 {
            let r = rng.next() % 100
            if r < 45 { _ = q.push(rng.next() % 30 == 0 ? key(Int(rng.next() % 50_000)) : delta(Int(rng.next() % 30_000))) }
            else if r < 70 { _ = q.push(.audio([0], millis: 10)) }
            else if r < 72 { _ = q.push(.config([1])) }
            else {
                let dropsBefore = q.droppedVideo
                if case .video(_, let k)? = q.pop() {
                    if lastOutWasGap { #expect(k, "after a gap the first frame out must be a keyframe") }
                    lastOutWasGap = false
                }
                if q.droppedVideo != dropsBefore { lastOutWasGap = true }
            }
            // A drop happened during push? Then whatever comes next must be a key.
            if q.needKey { lastOutWasGap = true }
            #expect(q.videoCount <= q.maxVideoFrames)
            #expect(q.audioMillis <= q.maxAudioMillis)
        }
    }
}

@Suite struct MailboxTests {
    @Test func deliversInOrderThenFinishes() async {
        let m = Mailbox()
        m.push(.text("1")); m.push(.video([1], key: true)); m.push(.text("2"))
        #expect(await m.next() == .text("1"))
        #expect(await m.next() == .video([1], key: true))
        #expect(await m.next() == .text("2"))
        m.finish()
        #expect(await m.next() == nil)
        #expect(m.push(.text("after")) == false)
    }

    @Test func aWaitingReaderIsWokenByPush() async {
        let m = Mailbox()
        async let got = m.next()
        try? await Task.sleep(for: .milliseconds(20))
        m.push(.text("hello"))
        #expect(await got == .text("hello"))
    }

    @Test func finishWakesAWaitingReader() async {
        let m = Mailbox()
        async let got = m.next()
        try? await Task.sleep(for: .milliseconds(20))
        m.finish()
        #expect(await got == nil)
    }

    @Test func byeEndsTheStreamAfterItIsRead() async {
        let m = Mailbox()
        m.push(.bye("stopped"))
        #expect(await m.next() == .bye("stopped"))
        #expect(await m.next() == nil)
    }

    /// Four producer threads, one consumer: nothing lost (text is never dropped) and
    /// each producer's messages arrive in the order it sent them.
    @Test func concurrentProducersKeepPerProducerOrder() async {
        let m = Mailbox()
        let perThread = 2000
        DispatchQueue.concurrentPerform(iterations: 4) { t in
            for i in 0..<perThread { m.push(.text("\(t):\(i)")) }
        }
        var last = [Int](repeating: -1, count: 4)
        var count = 0
        while count < 4 * perThread, let item = await m.next() {
            guard case .text(let s) = item else { continue }
            let parts = s.split(separator: ":").map { Int($0)! }
            #expect(parts[1] == last[parts[0]] + 1)
            last[parts[0]] = parts[1]
            count += 1
        }
        #expect(count == 4 * perThread)
    }

    @Test func pushFromManyThreadsWhileReading() async {
        let m = Mailbox()
        let reader = Task { () -> Int in
            var n = 0
            while let _ = await m.next() { n += 1 }
            return n
        }
        DispatchQueue.concurrentPerform(iterations: 8) { t in
            for i in 0..<500 { m.push(.text("\(t)-\(i)")) }
        }
        try? await Task.sleep(for: .milliseconds(100))
        m.finish()
        let n = await reader.value
        #expect(n <= 4000 && n > 0)
    }
}
