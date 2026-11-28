import Foundation
import Testing
@testable import KyoCore

@Suite struct FlickDetectorTests {
    /// Moves the pointer between `left` and `right`, `legs` times, each leg
    /// taking `legTime` seconds in 10 steps. Returns the times it fired.
    private func sweep(
        _ detector: inout FlickDetector, from left: Double = 100, to right: Double = 200,
        legs: Int, legTime: TimeInterval, startingAt start: TimeInterval = 0
    ) -> [TimeInterval] {
        var fired: [TimeInterval] = []
        var time = start
        for leg in 0..<legs {
            let (from, to) = leg.isMultiple(of: 2) ? (left, right) : (right, left)
            for step in 1...10 {
                time += legTime / 10
                let x = from + (to - from) * Double(step) / 10
                if detector.pointer(at: x, time: time) { fired.append(time) }
            }
        }
        return fired
    }

    @Test func quickBackAndForthFires() {
        var detector = FlickDetector()
        _ = detector.pointer(at: 100, time: 0)
        let fired = sweep(&detector, legs: 6, legTime: 0.12)
        #expect(fired.count == 1)
    }

    @Test func slowBackAndForthDoesNot() {
        var detector = FlickDetector()
        _ = detector.pointer(at: 100, time: 0)
        #expect(sweep(&detector, legs: 8, legTime: 0.6).isEmpty)
    }

    @Test func smallJitterDoesNot() {
        var detector = FlickDetector()
        _ = detector.pointer(at: 100, time: 0)
        #expect(sweep(&detector, from: 100, to: 110, legs: 12, legTime: 0.05).isEmpty)
    }

    @Test func oneWaySweepDoesNot() {
        var detector = FlickDetector()
        var fired = false
        for step in 0...100 {
            fired = fired || detector.pointer(at: Double(step * 5), time: Double(step) * 0.01)
        }
        #expect(!fired)
    }

    @Test func leavingTheZoneStartsOver() {
        var detector = FlickDetector()
        _ = detector.pointer(at: 100, time: 0)
        #expect(sweep(&detector, legs: 3, legTime: 0.1).isEmpty)
        _ = detector.pointer(at: nil, time: 0.31)
        _ = detector.pointer(at: 100, time: 0.32)
        // Three more turns alone are not enough.
        #expect(sweep(&detector, legs: 3, legTime: 0.1, startingAt: 0.32).isEmpty)
    }

    @Test func restsBeforeFiringAgain() {
        var detector = FlickDetector()
        _ = detector.pointer(at: 100, time: 0)
        // Twelve quick legs over 1.2 seconds: fires once, then rests.
        let fired = sweep(&detector, legs: 12, legTime: 0.1)
        #expect(fired.count == 1)
        // After the rest, it can fire again.
        let later = sweep(&detector, legs: 6, legTime: 0.1, startingAt: 5)
        #expect(later.count == 1)
    }
}
