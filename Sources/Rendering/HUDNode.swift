import SpriteKit

/// Score, best score and the short messages around the ring.
final class HUDNode: SKNode {
    private let center = SKLabelNode()
    private let underCenter = SKLabelNode()
    private let top = SKLabelNode()
    private let message = SKLabelNode()
    private let detail = SKLabelNode()
    private var radius: CGFloat = 100
    private var maxWidth: CGFloat = 300
    /// What each label shows now, so text is laid out again only when it changes.
    private var shown: [SKLabelNode: String] = [:]

    override init() {
        super.init()
        for label in [center, underCenter, top, message, detail] {
            label.horizontalAlignmentMode = .center
            label.verticalAlignmentMode = .center
            label.zPosition = 5
            addChild(label)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The HUD is created in code")
    }

    func layout(radius: CGFloat, maxWidth: CGFloat) {
        self.radius = radius
        self.maxWidth = maxWidth
        shown.removeAll()
        top.position = CGPoint(x: 0, y: radius * 1.6)
        message.position = CGPoint(x: 0, y: -radius * 1.5)
        detail.position = CGPoint(x: 0, y: -radius * 1.5 - smallSize * 1.7)
    }

    func showReady(best: Int) {
        center.position = CGPoint(x: 0, y: radius * 0.08)
        underCenter.position = CGPoint(x: 0, y: -radius * 0.18)
        set(center, "Aftermark", size: radius * 0.24, weight: .bold, color: Theme.text)
        set(underCenter, L10n.start, size: smallSize, color: Theme.quietText)
        showBest(best)
        set(message, "", size: smallSize, color: Theme.text)
        set(detail, "", size: smallSize, color: Theme.quietText)
    }

    func showPlaying(score: Int, best: Int, hint: String) {
        center.position = .zero
        showScore(score)
        set(underCenter, "", size: smallSize, color: Theme.quietText)
        showBest(best)
        set(message, hint, size: smallSize, color: Theme.text)
        set(detail, "", size: smallSize, color: Theme.quietText)
    }

    func showOver(score: Int, best: Int, isNewBest: Bool, killer: Spike, secondsAgo: Double, canRetry: Bool) {
        center.position = CGPoint(x: 0, y: radius * 0.1)
        underCenter.position = CGPoint(x: 0, y: -radius * 0.28)
        showScore(score)
        set(underCenter, canRetry ? L10n.retry : "", size: smallSize, color: Theme.quietText)
        if isNewBest {
            set(top, L10n.newBest, size: smallSize, color: Theme.dot)
        } else {
            showBest(best)
        }
        switch killer.cause {
        case .flip:
            set(message, L10n.ownSpike, size: smallSize * 1.15, color: Theme.text)
            set(detail, L10n.tapped(secondsAgo: secondsAgo), size: smallSize, color: Theme.quietText)
        case .missedSpark:
            set(message, L10n.missedSpark, size: smallSize * 1.15, color: Theme.text)
            set(detail, L10n.missed(secondsAgo: secondsAgo), size: smallSize, color: Theme.quietText)
        }
    }

    /// A small bounce when the score goes up.
    func popScore() {
        center.removeAllActions()
        center.setScale(1.18)
        center.run(.scale(to: 1, duration: 0.16))
    }

    private var smallSize: CGFloat { max(14, radius * 0.125) }

    private func showScore(_ score: Int) {
        set(center, String(score), size: radius * 0.5, weight: .bold, color: Theme.text)
    }

    private func showBest(_ best: Int) {
        set(top, best > 0 ? L10n.best(best) : "", size: smallSize, color: Theme.quietText)
    }

    private func set(
        _ label: SKLabelNode,
        _ text: String,
        size: CGFloat,
        weight: UIFont.Weight = .semibold,
        color: SKColor
    ) {
        let content = "\(text)|\(size)|\(color)"
        guard shown[label] != content else { return }
        shown[label] = content
        label.isHidden = text.isEmpty
        guard !text.isEmpty else { return }
        if label !== center { label.setScale(1) }
        label.attributedText = NSAttributedString(
            string: text,
            attributes: [.font: Theme.font(size: size, weight: weight), .foregroundColor: color]
        )
        guard label !== center else { return }
        // Text inside the ring must stay clear of the spikes on the inside.
        let limit = label === underCenter ? radius * 1.35 : maxWidth
        if label.frame.width > limit { label.setScale(limit / label.frame.width) }
    }
}
