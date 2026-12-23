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
        top.position = CGPoint(x: 0, y: radius * 1.62)
        message.position = CGPoint(x: 0, y: -radius * 1.55)
        detail.position = CGPoint(x: 0, y: -radius * 1.55 - smallSize * 1.7)
    }

    func showReady(best: Int) {
        center.position = CGPoint(x: 0, y: radius * 0.08)
        underCenter.position = CGPoint(x: 0, y: -radius * 0.18)
        set(center, "Aftermark", size: radius * 0.24, weight: .bold, color: Theme.text)
        set(underCenter, "Tap to start", size: smallSize, color: Theme.quietText)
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

    func showOver(score: Int, best: Int, isNewBest: Bool, killer: Spike, secondsAgo: Double) {
        center.position = CGPoint(x: 0, y: radius * 0.1)
        underCenter.position = CGPoint(x: 0, y: -radius * 0.28)
        showScore(score)
        set(underCenter, "Tap to retry", size: smallSize, color: Theme.quietText)
        if isNewBest {
            set(top, "New best!", size: smallSize, color: Theme.dot)
        } else {
            showBest(best)
        }
        let ago = String(format: "%.1f", secondsAgo)
        switch killer.cause {
        case .flip:
            set(message, "You hit your own spike", size: smallSize * 1.15, color: Theme.text)
            set(detail, "You tapped here \(ago) seconds ago", size: smallSize, color: Theme.quietText)
        case .missedSpark:
            set(message, "You hit a spark you missed", size: smallSize * 1.15, color: Theme.text)
            set(detail, "You missed it \(ago) seconds ago", size: smallSize, color: Theme.quietText)
        }
    }

    private var smallSize: CGFloat { max(14, radius * 0.125) }

    private func showScore(_ score: Int) {
        set(center, String(score), size: radius * 0.5, weight: .bold, color: Theme.text)
    }

    private func showBest(_ best: Int) {
        set(top, best > 0 ? "Best \(best)" : "", size: smallSize, color: Theme.quietText)
    }

    private func set(
        _ label: SKLabelNode,
        _ text: String,
        size: CGFloat,
        weight: UIFont.Weight = .semibold,
        color: SKColor
    ) {
        label.isHidden = text.isEmpty
        guard !text.isEmpty else { return }
        label.setScale(1)
        label.attributedText = NSAttributedString(
            string: text,
            attributes: [.font: Theme.font(size: size, weight: weight), .foregroundColor: color]
        )
        if label.frame.width > maxWidth { label.setScale(maxWidth / label.frame.width) }
    }
}
