import Foundation

/// Every number that shapes the game. Keep in step with CONFIG in Web/index.html.
struct GameConfig {
    struct OpeningSpark {
        let travel: Double
        let isInside: Bool
    }

    /// Fixed length of one rules step, in seconds.
    var stepSeconds = 1.0 / 120.0

    // MARK: Difficulty

    /// Seconds for one lap at the start and at full difficulty.
    var lapSecondsStart = 3.3
    var lapSecondsPeak = 2.3
    /// Difficulty stops rising after this many seconds.
    var rampSeconds = 60.0
    var sparksPerLapStart = 2.6
    var sparksPerLapPeak = 4.0

    // MARK: Spikes and sparks

    /// Half width of the deadly zone around a spike.
    var spikeHitDegrees = 7.0
    /// Half width of the zone where a spark is caught.
    var sparkCatchDegrees = 8.0
    /// A spike never forms closer than this to one on the other side, so the ring is never walled off.
    var wallGapDegrees = 32.0
    /// How far ahead sparks appear. Must stay below one lap.
    var lookaheadLaps = 0.7
    /// Random shift of a spark, as a share of the spacing between sparks.
    var sparkJitter = 0.22
    /// Chance that the next spark is on the other side.
    var sideSwitchChance = 0.62
    /// The same first sparks in every run. They teach the game without words.
    var openingSparks = [
        OpeningSpark(travel: 0.35, isInside: false),
        OpeningSpark(travel: 0.75, isInside: true),
        OpeningSpark(travel: 1.15, isInside: false)
    ]

    // MARK: Fairness check

    var routeStepDegrees = 2.0
    /// Extra room the check wants on each side of a spike.
    var routeMarginDegrees = 3.0
    /// Quickest pair of taps the check may ask for.
    var routeTapGapSeconds = 0.22

    // MARK: Continuing and ads

    /// Below this score a run is not worth continuing, so no video is offered.
    var continueMinimumScore = 5
    /// Skipping the video shows a short ad, but never two ads of any kind within this many seconds.
    var secondsBetweenAds = 60.0

    // MARK: Feel

    /// The colors change every time the score grows by this much.
    var pointsPerPalette = 10
    /// Length of the wave that runs outward when they do.
    var waveSeconds = 0.5
    /// Taps are ignored for this long after a crash, so a late tap does not skip the result.
    var retryDelay = 0.35
    /// Time the dot takes to cross the ring on screen. The rules switch sides at once.
    var flipSeconds = 0.08
    /// Time a new spark or spike takes to grow to full size.
    var growSeconds = 0.14
    /// How long the dot's trail stays visible.
    var trailSeconds = 0.2
    /// How long the ring shakes after a crash. It does not shake when Reduce Motion is on.
    var shakeSeconds = 0.3
    /// How far the ring shakes, as a share of its radius.
    var shakeDistance = 0.07
    /// Longest frame the game catches up on, in seconds.
    var longestFrame = 0.05

    static let standard = GameConfig()
}
