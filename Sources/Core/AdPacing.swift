import Foundation

/// Decides when an interstitial is allowed, so ads never feel constant. Times are in seconds.
struct AdPacing {
    private let runsBetweenAds: Int
    private let secondsBetweenAds: Double
    private var runs = 0
    private var lastAd: Double

    /// Opening the game counts like an ad, so the first minutes are always free of them.
    init(config: GameConfig, now: Double) {
        runsBetweenAds = config.runsBetweenAds
        secondsBetweenAds = config.secondsBetweenAds
        lastAd = now
    }

    mutating func runFinished() {
        runs += 1
    }

    mutating func adShown(at now: Double) {
        runs = 0
        lastAd = now
    }

    func isAdDue(at now: Double) -> Bool {
        runs >= runsBetweenAds && now - lastAd >= secondsBetweenAds
    }
}
