#if DEBUG
import Foundation

/// A recorded run given as launch arguments: -replaySeed 7 -replayTaps 120,340
/// It plays at normal speed, and -replayNext says what to do after the crash.
/// With -replayStop 900 it jumps to that step and freezes for a screenshot.
struct DebugReplay {
    enum Next: String {
        /// Watches the test video.
        case video
        /// Shows the test ad between runs without waiting for its turn.
        case ad
        /// Continues as if a video had been watched.
        case revive
    }

    let seed: UInt32
    let taps: Set<Int>
    let stopStep: Int?
    let next: Next?

    static func fromLaunchArguments() -> DebugReplay? {
        let defaults = UserDefaults.standard
        guard let seed = defaults.string(forKey: "replaySeed").flatMap({ UInt32($0) }) else { return nil }
        let taps = (defaults.string(forKey: "replayTaps") ?? "").split(separator: ",").compactMap { Int($0) }
        let stop = defaults.string(forKey: "replayStop").flatMap { Int($0) }
        let next = defaults.string(forKey: "replayNext").flatMap { Next(rawValue: $0) }
        return DebugReplay(seed: seed, taps: Set(taps), stopStep: stop, next: next)
    }
}
#endif
