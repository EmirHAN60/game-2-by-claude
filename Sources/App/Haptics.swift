import UIKit

/// Short vibrations. iPhones without haptics, and players who turned them off, simply feel nothing.
@MainActor
final class Haptics {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let notice = UINotificationFeedbackGenerator()

    /// Wakes the hardware so the next vibration has no delay.
    func prepare() {
        light.prepare()
        soft.prepare()
        rigid.prepare()
        notice.prepare()
    }

    func flip() {
        light.impactOccurred(intensity: 0.6)
        light.prepare()
    }

    func spark() {
        soft.impactOccurred(intensity: 0.8)
        soft.prepare()
    }

    func missedSpark() {
        rigid.impactOccurred(intensity: 0.5)
    }

    func crash() {
        notice.notificationOccurred(.error)
    }
}
