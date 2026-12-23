import SpriteKit

/// Colors and proportions. Lengths are shares of the ring's radius.
enum Theme {
    static let ground = color(0x0B1020)
    /// The ring's color at the start of a run and at full difficulty.
    static let ring = color(0x5B6A9A)
    static let hotRing = color(0xA85CD6)
    static let dot = color(0x35E6FF)
    static let spark = color(0xFFFFFF)
    static let spike = color(0xFF3D9A)
    static let text = color(0xE8ECFF)
    static let quietText = color(0x9AA7D4)

    static let ringWidth: CGFloat = 0.03
    static let laneOffset: CGFloat = 0.13
    static let dotRadius: CGFloat = 0.085
    static let sparkRadius: CGFloat = 0.075
    static let spikeBase: CGFloat = 0.015
    static let spikeHeight: CGFloat = 0.25
    static let spikeHalfDegrees: CGFloat = 4.5
    static let markerRadius: CGFloat = 0.21
    static let particleRadius: CGFloat = 0.028

    static let dotGlowRadius: CGFloat = 0.36
    static let sparkGlowRadius: CGFloat = 0.24
    static let spikeGlowRadius: CGFloat = 0.3

    /// Travel 0 is the top of the ring, and travel grows clockwise.
    static func point(_ travel: Double, distance: CGFloat) -> CGPoint {
        let angle = CGFloat(travel * 2 * Double.pi)
        return CGPoint(x: sin(angle) * distance, y: cos(angle) * distance)
    }

    static func font(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let system = UIFont.systemFont(ofSize: size, weight: weight)
        guard let rounded = system.fontDescriptor.withDesign(.rounded) else { return system }
        return UIFont(descriptor: rounded, size: size)
    }

    static func ring(heat: Double) -> SKColor {
        var cool = (red: CGFloat(0), green: CGFloat(0), blue: CGFloat(0), alpha: CGFloat(0))
        var hot = cool
        ring.getRed(&cool.red, green: &cool.green, blue: &cool.blue, alpha: &cool.alpha)
        hotRing.getRed(&hot.red, green: &hot.green, blue: &hot.blue, alpha: &hot.alpha)
        let share = CGFloat(heat)
        return SKColor(
            red: cool.red + (hot.red - cool.red) * share,
            green: cool.green + (hot.green - cool.green) * share,
            blue: cool.blue + (hot.blue - cool.blue) * share,
            alpha: 1
        )
    }

    private static func color(_ hex: UInt32) -> SKColor {
        SKColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
