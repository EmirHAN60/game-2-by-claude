import Foundation

/// Checks that a player could still collect a spark without hitting a spike.
/// It looks less than one lap ahead, so spikes from future taps cannot matter yet.
struct RoutePlanner {
    private struct Goal {
        let travel: Double
        let isInside: Bool
    }

    private let config: GameConfig
    private let start: Double
    private let startsInside: Bool
    private let lapSeconds: Double
    private let spikes: [Spike]
    private let waiting: [Goal]

    init(simulation: RingSimulation) {
        config = simulation.config
        start = simulation.travel
        startsInside = simulation.isInside
        lapSeconds = simulation.lapSeconds
        spikes = simulation.spikes
        waiting = simulation.sparks.map { Goal(travel: $0.travel, isInside: $0.isInside) }
    }

    /// True when the spark can be collected along with those already on the ring.
    /// If those are already out of reach, the new spark only has to be reachable by itself.
    func canReach(travel: Double, isInside: Bool) -> Bool {
        let goal = Goal(travel: travel, isInside: isInside)
        if hasRoute(through: waiting + [goal]) { return true }
        return !hasRoute(through: waiting) && hasRoute(through: [goal])
    }

    private func hasRoute(through goals: [Goal]) -> Bool {
        let stepLaps = config.routeStepDegrees / 360
        let half = (config.spikeHitDegrees + config.routeMarginDegrees) / 360
        let tapGap = max(1, Int((config.routeTapGapSeconds / lapSeconds / stepLaps).rounded(.up)))
        let end = goals.reduce(start) { max($0, $1.travel) } + half

        // Steps since the last tap on the best route on each side (outside, inside). -1 means no route.
        var waits = startsInside ? [-1, tapGap] : [tapGap, -1]
        var index = 1
        while start + Double(index) * stepLaps <= end {
            let position = start + Double(index) * stepLaps
            var next = [-1, -1]
            for side in 0...1 {
                let inside = side == 1
                if isBlocked(position, isInside: inside, half: half) { continue }
                let missesGoal = goals.contains {
                    $0.isInside != inside && abs($0.travel - position) <= stepLaps / 2
                }
                if missesGoal { continue }
                let stay = waits[side] >= 0 ? min(tapGap, waits[side] + 1) : -1
                let cross = waits[1 - side] >= tapGap ? 0 : -1
                next[side] = max(stay, cross)
            }
            if next[0] < 0 && next[1] < 0 { return false }
            waits = next
            index += 1
        }
        return true
    }

    private func isBlocked(_ position: Double, isInside: Bool, half: Double) -> Bool {
        spikes.contains {
            $0.isInside == isInside
                && position < $0.travel + 1 + half
                && position - $0.travel > 0.5
                && Ring.distance($0.travel, position) < half
        }
    }
}
