import Foundation

/// The complete rules of one run, without any drawing.
/// Travel is measured in laps since the start, clockwise from the top of the ring.
struct RingSimulation {
    let config: GameConfig

    private(set) var travel = 0.0
    private(set) var elapsed = 0.0
    private(set) var isInside = false
    private(set) var score = 0
    private(set) var sparks: [Spark] = []
    private(set) var spikes: [Spike] = []
    /// The spike that ended the run.
    private(set) var killer: Spike?

    private var random: SeededRandom
    private var nextID = 1
    private var openingIndex = 0
    private var lastSlot = 0.0
    private var lastSparkInside = false

    init(config: GameConfig, seed: UInt32) {
        self.config = config
        random = SeededRandom(seed: seed)
        planSparks()
    }

    var isOver: Bool { killer != nil }

    /// Rises from 0 to 1, then stays there.
    var ramp: Double { min(1, elapsed / config.rampSeconds) }

    var lapSeconds: Double {
        config.lapSecondsStart + (config.lapSecondsPeak - config.lapSecondsStart) * ramp
    }

    private var sparksPerLap: Double {
        config.sparksPerLapStart + (config.sparksPerLapPeak - config.sparksPerLapStart) * ramp
    }

    // MARK: Playing

    /// Moves the dot to the other side and leaves a spike on the side it was on.
    mutating func flip() {
        guard !isOver else { return }
        leaveSpike(cause: .flip)
        isInside.toggle()
    }

    /// Advances the run by one fixed step.
    mutating func step() {
        guard !isOver else { return }
        elapsed += config.stepSeconds
        travel += config.stepSeconds / lapSeconds

        passSparks()

        let hit = config.spikeHitDegrees / 360
        let now = travel
        let side = isInside
        spikes.removeAll { now >= $0.travel + 1 + hit * 1.5 }
        killer = spikes.first {
            $0.isInside == side && now - $0.travel > 0.5 && Ring.distance($0.travel, now) < hit
        }
        if killer == nil { planSparks() }
    }

    private mutating func passSparks() {
        let reach = config.sparkCatchDegrees / 360
        for index in sparks.indices.reversed() {
            let ahead = sparks[index].travel - travel
            if abs(ahead) <= reach && sparks[index].isInside == isInside {
                sparks.remove(at: index)
                score += 1
            } else if ahead < -reach {
                sparks.remove(at: index)
                leaveSpike(cause: .missedSpark)
            }
        }
    }

    private mutating func leaveSpike(cause: Spike.Cause) {
        let wallGap = config.wallGapDegrees / 360
        let wouldFormWall = spikes.contains {
            $0.isInside != isInside && Ring.distance($0.travel, travel) < wallGap
        }
        guard !wouldFormWall else { return }
        spikes.append(Spike(id: takeID(), travel: travel, isInside: isInside, cause: cause, madeAt: elapsed))
    }

    // MARK: Placing sparks

    /// Adds the sparks that have come into view. A spark appears only where a safe route to it exists.
    private mutating func planSparks() {
        while true {
            if openingIndex < config.openingSparks.count {
                let opening = config.openingSparks[openingIndex]
                guard opening.travel <= travel + config.lookaheadLaps else { return }
                openingIndex += 1
                lastSlot = opening.travel
                addSpark(travel: opening.travel, isInside: opening.isInside)
                continue
            }

            let spacing = 1 / sparksPerLap
            let slot = lastSlot + spacing
            guard slot <= travel + config.lookaheadLaps else { return }
            lastSlot = slot
            let place = slot + (random.next() * 2 - 1) * config.sparkJitter * spacing
            let switchesSide = random.next() < config.sideSwitchChance
            let inside = switchesSide ? !lastSparkInside : lastSparkInside
            let planner = RoutePlanner(simulation: self)
            if planner.canReach(travel: place, isInside: inside) {
                addSpark(travel: place, isInside: inside)
            } else if planner.canReach(travel: place, isInside: !inside) {
                addSpark(travel: place, isInside: !inside)
            }
        }
    }

    private mutating func addSpark(travel: Double, isInside: Bool) {
        sparks.append(Spark(id: takeID(), travel: travel, isInside: isInside))
        lastSparkInside = isInside
    }

    private mutating func takeID() -> Int {
        defer { nextID += 1 }
        return nextID
    }
}
