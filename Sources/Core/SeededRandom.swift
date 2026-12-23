import Foundation

/// Small repeatable random source. The browser version uses the same one, so a seed gives the same run in both.
struct SeededRandom {
    private var state: UInt32

    init(seed: UInt32) {
        state = seed
    }

    /// A number from 0 up to, but not including, 1.
    mutating func next() -> Double {
        state = state &+ 0x6D2B_79F5
        var mixed = state
        mixed = (mixed ^ (mixed >> 15)) &* (mixed | 1)
        mixed ^= mixed &+ ((mixed ^ (mixed >> 7)) &* (mixed | 61))
        return Double(mixed ^ (mixed >> 14)) / 4_294_967_296
    }
}
