import Foundation

/// Ad and product identifiers. Do not edit them here: they all live in `Config/Info.plist`.
struct MonetizationConfig {
    /// Empty turns interstitials off.
    let interstitialUnitID: String
    /// Empty removes the "watch a video to continue" offer.
    let rewardedUnitID: String
    /// Empty removes the Remove Ads purchase.
    let removeAdsProductID: String

    static let current = MonetizationConfig(info: Bundle.main.infoDictionary ?? [:])

    init(info: [String: Any]) {
        let section = info["AftermarkMonetization"] as? [String: Any] ?? [:]
        interstitialUnitID = section["InterstitialAdUnitID"] as? String ?? ""
        rewardedUnitID = section["RewardedAdUnitID"] as? String ?? ""
        removeAdsProductID = section["RemoveAdsProductID"] as? String ?? ""
    }
}
