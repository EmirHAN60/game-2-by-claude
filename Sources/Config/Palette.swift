import SpriteKit

/// One set of colors. Sparks stay white and spikes keep their shape, so the game reads the same in every set.
struct Palette {
    let dot: SKColor
    let spike: SKColor
    /// The ring's color at the start of a run and at full difficulty.
    let ring: SKColor
    let hotRing: SKColor

    /// The browser version has the same sets in PALETTES.
    static let all = [
        Palette(dot: 0x35E6FF, spike: 0xFF3D9A, ring: 0x5B6A9A, hotRing: 0xA85CD6),
        Palette(dot: 0x8CFF6B, spike: 0xFF7A2F, ring: 0x4F7F86, hotRing: 0xD0A03C),
        Palette(dot: 0xFFD84A, spike: 0xA07BFF, ring: 0x8A705C, hotRing: 0xFF7062),
        Palette(dot: 0xC3B0FF, spike: 0xFF5A4A, ring: 0x4D6FA8, hotRing: 0x35C4D6),
        Palette(dot: 0xFF9F5A, spike: 0x3DF0D0, ring: 0x7A5A8C, hotRing: 0xE85A96)
    ]

    private init(dot: UInt32, spike: UInt32, ring: UInt32, hotRing: UInt32) {
        self.dot = Theme.color(dot)
        self.spike = Theme.color(spike)
        self.ring = Theme.color(ring)
        self.hotRing = Theme.color(hotRing)
    }
}
