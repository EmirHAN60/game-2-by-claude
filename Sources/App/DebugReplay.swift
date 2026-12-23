#if DEBUG
import Foundation

/// A recorded run given as launch arguments: -replaySeed 7 -replayTaps 120,340 -replaySteps 900
struct DebugReplay {
    let seed: UInt32
    let taps: Set<Int>
    let steps: Int

    static func fromLaunchArguments() -> DebugReplay? {
        let defaults = UserDefaults.standard
        guard
            let seed = defaults.string(forKey: "replaySeed").flatMap({ UInt32($0) }),
            let steps = defaults.string(forKey: "replaySteps").flatMap({ Int($0) })
        else { return nil }
        let taps = (defaults.string(forKey: "replayTaps") ?? "").split(separator: ",").compactMap { Int($0) }
        return DebugReplay(seed: seed, taps: Set(taps), steps: steps)
    }

    func play(config: GameConfig) -> RingSimulation {
        var simulation = RingSimulation(config: config, seed: seed)
        for step in 0..<steps where !simulation.isOver {
            if taps.contains(step) { simulation.flip() }
            simulation.step()
        }
        return simulation
    }
}
#endif
