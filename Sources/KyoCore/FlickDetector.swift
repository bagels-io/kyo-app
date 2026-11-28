import Foundation

/// Notices the pointer being flicked quickly back and forth, side to side.
///
/// A turn counts once the pointer has come back `minimumLeg` points from the
/// furthest it went, so the small wobble of a hand moving one way is not
/// mistaken for a change of direction.
public struct FlickDetector: Sendable {
    /// Points the pointer has to travel back for a turn to count.
    public var minimumLeg: Double = 30
    /// Turns needed, all within `window` seconds.
    public var turnsNeeded = 4
    public var window: TimeInterval = 1
    /// Seconds after firing before it can fire again.
    public var rest: TimeInterval = 1.5

    private var direction = 0
    /// Where the current leg started, or the furthest it has reached.
    private var extreme: Double?
    private var turns: [TimeInterval] = []
    private var restUntil: TimeInterval = -.infinity

    public init() {}

    /// Feed every pointer movement: its x, or nil when it is outside the area
    /// being watched. Returns true when a flick has just been completed.
    public mutating func pointer(at x: Double?, time: TimeInterval) -> Bool {
        guard let x else {
            direction = 0
            extreme = nil
            turns = []
            return false
        }
        guard let reached = extreme else {
            extreme = x
            return false
        }
        switch direction {
        case 0:
            if abs(x - reached) >= minimumLeg {
                direction = x > reached ? 1 : -1
                extreme = x
            }
            return false
        case 1 where x > reached, -1 where x < reached:
            extreme = x
            return false
        default:
            guard abs(x - reached) >= minimumLeg else { return false }
            direction = -direction
            extreme = x
            return turned(at: time)
        }
    }

    private mutating func turned(at time: TimeInterval) -> Bool {
        guard time >= restUntil else { return false }
        turns = turns.filter { time - $0 <= window } + [time]
        guard turns.count >= turnsNeeded else { return false }
        turns = []
        restUntil = time + rest
        return true
    }
}
