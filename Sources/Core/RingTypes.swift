import Foundation

/// Something the player collects by being on its side of the ring.
struct Spark: Identifiable {
    let id: Int
    let travel: Double
    let isInside: Bool
}

/// A mark the player left. It comes back exactly once, one lap later.
struct Spike: Identifiable {
    enum Cause: String {
        case flip
        case missedSpark
    }

    let id: Int
    let travel: Double
    let isInside: Bool
    let cause: Cause
    /// Seconds into the run when the player made it.
    let madeAt: Double
}

/// Something that just happened, for sound, haptics and effects. `isInside` is the side it happened on.
struct RingEvent {
    enum Kind {
        case flip
        case spark
        case missedSpark
        case crash
    }

    let kind: Kind
    let travel: Double
    let isInside: Bool
}

enum Ring {
    /// Shortest way around the ring between two positions, in laps.
    static func distance(_ first: Double, _ second: Double) -> Double {
        let gap = abs(first - second).truncatingRemainder(dividingBy: 1)
        return min(gap, 1 - gap)
    }
}
