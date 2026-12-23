import SpriteKit

/// Colors and proportions. Lengths are shares of the ring's radius.
enum Theme {
    static let ground = color(0x0B1020)
    static let ring = color(0x5B6A9A)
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

    static func font(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let system = UIFont.systemFont(ofSize: size, weight: weight)
        guard let rounded = system.fontDescriptor.withDesign(.rounded) else { return system }
        return UIFont(descriptor: rounded, size: size)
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
