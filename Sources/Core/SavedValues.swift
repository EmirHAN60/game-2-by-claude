import Foundation

/// The few things the game remembers, on this device only.
struct SavedValues {
    private enum Key {
        static let best = "bestScore"
        static let ownsRemoveAds = "ownsRemoveAds"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var best: Int {
        get { defaults.integer(forKey: Key.best) }
        nonmutating set { defaults.set(newValue, forKey: Key.best) }
    }

    /// A copy of what the App Store said last, so ads stay away right from launch and without a connection.
    var ownsRemoveAds: Bool {
        get { defaults.bool(forKey: Key.ownsRemoveAds) }
        nonmutating set { defaults.set(newValue, forKey: Key.ownsRemoveAds) }
    }
}
