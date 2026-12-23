import Foundation

/// Every text the player can see. Translations live in `Resources/Localizable.xcstrings`.
/// iOS picks the device's language and falls back to English.
enum L10n {
    static var start: String { String(localized: "start", defaultValue: "Tap to start") }
    static var retry: String { String(localized: "retry", defaultValue: "Tap to retry") }
    static var hint: String { String(localized: "hint", defaultValue: "Tap to switch sides") }
    static var paused: String { String(localized: "paused", defaultValue: "Paused. Tap to continue") }
    static var newBest: String { String(localized: "newBest", defaultValue: "New best!") }
    static var ownSpike: String { String(localized: "ownSpike", defaultValue: "You hit your own spike") }
    static var missedSpark: String { String(localized: "missedSpark", defaultValue: "You hit a spark you missed") }

    static var resume: String { String(localized: "resume", defaultValue: "Tap to continue") }
    static var watchVideo: String { String(localized: "watchVideo", defaultValue: "Watch a video to continue") }
    static var skip: String { String(localized: "skip", defaultValue: "Skip") }
    static var removeAds: String { String(localized: "removeAds", defaultValue: "Remove ads") }
    static var removeAdsNote: String { String(localized: "removeAdsNote", defaultValue: "Removes the ads between runs. Videos you choose to watch stay.") }
    static var restore: String { String(localized: "restore", defaultValue: "Restore purchases") }
    static var privacy: String { String(localized: "privacy", defaultValue: "Privacy choices") }
    static var cancel: String { String(localized: "cancel", defaultValue: "Cancel") }
    static var ok: String { String(localized: "ok", defaultValue: "OK") }
    static var adsRemoved: String { String(localized: "adsRemoved", defaultValue: "Ads are removed. Thank you!") }
    static var nothingToRestore: String { String(localized: "nothingToRestore", defaultValue: "No earlier purchase was found.") }
    static var purchasePending: String { String(localized: "purchasePending", defaultValue: "The purchase is waiting for approval.") }
    static var purchaseFailed: String { String(localized: "purchaseFailed", defaultValue: "That didn’t work. Please try again later.") }

    static func removeAds(price: String) -> String {
        String(localized: "removeAdsPrice", defaultValue: "Remove ads (\(price))")
    }

    static func best(_ score: Int) -> String {
        String(localized: "best", defaultValue: "Best \(score)")
    }

    static func tapped(secondsAgo: Double) -> String {
        String(localized: "tappedAgo", defaultValue: "You tapped here \(oneDecimal(secondsAgo)) seconds ago")
    }

    static func missed(secondsAgo: Double) -> String {
        String(localized: "missedAgo", defaultValue: "You missed it \(oneDecimal(secondsAgo)) seconds ago")
    }

    private static func oneDecimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }
}
