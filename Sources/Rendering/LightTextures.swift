import SpriteKit
import UIKit

/// Soft lights and discs, drawn once and reused, so glow costs almost nothing per frame.
@MainActor
enum LightTextures {
    static let dot = glow(Theme.dot)
    static let spark = glow(Theme.spark)
    static let spike = glow(Theme.spike)

    static let disc: SKTexture = {
        let size = CGSize(width: 32, height: 32)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1))
        }
        return SKTexture(image: image)
    }()

    private static func glow(_ color: SKColor) -> SKTexture {
        let side: CGFloat = 128
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
            let colors = [0.67, 0.33, 0.1, 0].map { color.withAlphaComponent($0).cgColor } as CFArray
            let stops: [CGFloat] = [0, 0.25, 0.55, 1]
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: stops) else { return }
            let middle = CGPoint(x: side / 2, y: side / 2)
            context.cgContext.drawRadialGradient(
                gradient, startCenter: middle, startRadius: 0, endCenter: middle, endRadius: side / 2, options: []
            )
        }
        return SKTexture(image: image)
    }

    static func light(_ texture: SKTexture, radius: CGFloat, alpha: CGFloat) -> SKSpriteNode {
        let node = SKSpriteNode(texture: texture, size: CGSize(width: radius * 2, height: radius * 2))
        node.blendMode = .add
        node.alpha = alpha
        return node
    }
}
