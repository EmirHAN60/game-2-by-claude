import SpriteKit
import SwiftUI

struct GameView: UIViewRepresentable {
    func makeUIView(context: Context) -> GameSKView { GameSKView(frame: .zero) }
    func updateUIView(_ uiView: GameSKView, context: Context) {}
}

/// Hosts the scene and keeps its size in step with the window.
final class GameSKView: SKView {
    private var gameScene: GameScene?

    override init(frame: CGRect) {
        super.init(frame: frame)
        ignoresSiblingOrder = true
        preferredFramesPerSecond = 120
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The game view is created in code")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0 else { return }
        if let gameScene {
            gameScene.size = bounds.size
        } else {
            let scene = GameScene(config: .standard, size: bounds.size)
            gameScene = scene
            presentScene(scene)
        }
    }
}
