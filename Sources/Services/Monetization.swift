import UIKit

/// Everything that can earn money, in one place. Without a connection it all steps aside and the game goes on.
@MainActor
final class Monetization {
    let consent = AdConsent()
    let store: RemoveAdsStore

    private let interstitials: InterstitialAds
    private let video: RewardedVideo
    private let hasAds: Bool
    private var pacing: AdPacing

    init(game: GameConfig, identifiers: MonetizationConfig, saved: SavedValues) {
        store = RemoveAdsStore(productID: identifiers.removeAdsProductID, saved: saved)
        interstitials = InterstitialAds(unitID: identifiers.interstitialUnitID)
        video = RewardedVideo(unitID: identifiers.rewardedUnitID)
        hasAds = !identifiers.interstitialUnitID.isEmpty || !identifiers.rewardedUnitID.isEmpty
        pacing = AdPacing(config: game, now: Self.now)
    }

    func start() {
        store.start()
        guard hasAds else { return }
        consent.start { [interstitials, video] in
            interstitials.start()
            video.start()
        }
    }

    func runFinished() {
        pacing.runFinished()
    }

    // MARK: Video to continue

    var isVideoReady: Bool { video.isReady }

    /// `completion` gets true only when the player watched long enough.
    func showVideo(from presenter: UIViewController, completion: @escaping (Bool) -> Void) {
        video.show(from: presenter) { [weak self] isEarned in
            self?.pacing.adShown(at: Self.now)
            completion(isEarned)
        }
    }

    // MARK: Ads between runs

    var isInterstitialReady: Bool { interstitials.isReady }

    var isInterstitialDue: Bool {
        !store.isOwned && pacing.isAdDue(at: Self.now) && isInterstitialReady
    }

    func showInterstitial(from presenter: UIViewController, completion: @escaping () -> Void) {
        interstitials.show(from: presenter) { [weak self] in
            self?.pacing.adShown(at: Self.now)
            completion()
        }
    }

    private static var now: Double { ProcessInfo.processInfo.systemUptime }
}
