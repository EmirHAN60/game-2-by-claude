#if DEBUG
import Foundation

/// A recorded run given as launch arguments: -replaySeed 7 -replayTaps 120,340
/// It plays at normal speed. With -replayStop 900 it jumps to that step and freezes for a screenshot.
struct DebugReplay {
    let seed: UInt32
    let taps: Set<Int>
    let stopStep: Int?

    static func fromLaunchArguments() -> DebugReplay? {
        let defaults = UserDefaults.standard
        guard let seed = defaults.string(forKey: "replaySeed").flatMap({ UInt32($0) }) else { return nil }
        let taps = (defaults.string(forKey: "replayTaps") ?? "").split(separator: ",").compactMap { Int($0) }
        let stop = defaults.string(forKey: "replayStop").flatMap { Int($0) }
        return DebugReplay(seed: seed, taps: Set(taps), stopStep: stop)
    }
}
#endif
