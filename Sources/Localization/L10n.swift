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
