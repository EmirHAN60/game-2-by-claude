import SpriteKit

/// A rounded text button. The scene decides what a tap on it does.
final class PillButton: SKNode {
    private let background = SKShapeNode()
    private let label = SKLabelNode()
    private(set) var size = CGSize.zero
    private var shown = ""

    override init() {
        super.init()
        label.horizontalAlignmentMode = .center
        label.verticalAlignmentMode = .center
        label.zPosition = 1
        addChild(background)
        addChild(label)
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Buttons are created in code")
    }

    func show(_ text: String, textSize: CGFloat, maxWidth: CGFloat, isFilled: Bool) {
        isHidden = false
        let content = "\(text)|\(textSize)|\(maxWidth)|\(isFilled)|\(Theme.dot)"
        guard content != shown else { return }
        shown = content

        label.setScale(1)
        label.attributedText = NSAttributedString(string: text, attributes: [
            .font: Theme.font(size: textSize, weight: .semibold),
            .foregroundColor: isFilled ? Theme.ground : Theme.text
        ])
        let height = max(44, textSize * 2.7)
        let width = min(maxWidth, label.frame.width + textSize * 2.6)
        let room = width - textSize * 1.4
        if label.frame.width > room { label.setScale(room / label.frame.width) }
        size = CGSize(width: width, height: height)
        background.path = CGPath(
            roundedRect: CGRect(x: -width / 2, y: -height / 2, width: width, height: height),
            cornerWidth: height / 2, cornerHeight: height / 2, transform: nil
        )
        background.fillColor = isFilled ? Theme.dot : .clear
        background.strokeColor = isFilled ? .clear : Theme.quietText
        background.lineWidth = 1.5
    }

    /// `point` is in the parent's coordinates.
    func isHit(at point: CGPoint) -> Bool {
        !isHidden && abs(point.x - position.x) <= size.width / 2 && abs(point.y - position.y) <= size.height / 2
    }
}
