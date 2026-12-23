import Foundation

/// Keeps ads apart, so skipping quickly several times does not show one ad after another. Times are in seconds.
struct AdPacing {
    private let secondsBetweenAds: Double
    private var lastAd = -Double.infinity

    init(config: GameConfig) {
        secondsBetweenAds = config.secondsBetweenAds
    }

    mutating func adShown(at now: Double) {
        lastAd = now
    }

    func isAdDue(at now: Double) -> Bool {
        now - lastAd >= secondsBetweenAds
    }
}
