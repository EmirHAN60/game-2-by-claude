import SpriteKit

/// Draws the ring and everything on it.
final class PlayfieldNode: SKNode {
    let effects: EffectsNode

    private let growSeconds: Double
    private let ring = SKShapeNode()
    private let ringGlow = [SKShapeNode(), SKShapeNode()]
    private let dot = SKShapeNode()
    private var dotGlow = SKSpriteNode()
    private let killerMarker = SKShapeNode()
    private var sparkNodes: [Int: SKNode] = [:]
    private var spikeNodes: [Int: SKNode] = [:]
    private var radius: CGFloat = 1

    init(config: GameConfig) {
        growSeconds = config.growSeconds
        effects = EffectsNode(trailSeconds: config.trailSeconds)
        super.init()
        for (node, alpha) in zip(ringGlow, [0.07, 0.13]) {
            node.fillColor = .clear
            node.alpha = alpha
            node.zPosition = -1
            addChild(node)
        }
        ring.fillColor = .clear
        dot.lineWidth = 0
        dot.zPosition = 4
        killerMarker.strokeColor = Theme.spark
        killerMarker.fillColor = .clear
        killerMarker.lineWidth = 2
        killerMarker.zPosition = 5
        killerMarker.isHidden = true
        effects.zPosition = 3
        addChild(ring)
        addChild(effects)
        addChild(dot)
        addChild(killerMarker)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The playfield is created in code")
    }

    func layout(radius: CGFloat) {
        self.radius = radius
        let outline = circle(radius)
        ring.path = outline
        ring.lineWidth = radius * Theme.ringWidth
        for (node, width) in zip(ringGlow, [0.16, 0.08] as [CGFloat]) {
            node.path = outline
            node.lineWidth = radius * width
        }
        dot.fillColor = Theme.dot
        dot.path = circle(radius * Theme.dotRadius)
        dotGlow.removeFromParent()
        dotGlow = LightTextures.light(Theme.dot, radius: radius * Theme.dotGlowRadius, alpha: 0.8)
        dotGlow.zPosition = 2
        addChild(dotGlow)
        killerMarker.path = circle(radius * Theme.markerRadius)
        effects.layout(radius: radius)
        reset()
    }

    /// Gives everything on the ring the colors of the current palette.
    func recolor() {
        dot.fillColor = Theme.dot
        dotGlow.texture = LightTextures.glow(Theme.dot)
        effects.recolor()
        for node in spikeNodes.values {
            (node.childNode(withName: Self.shapeName) as? SKShapeNode)?.fillColor = Theme.spike
            (node.childNode(withName: Self.glowName) as? SKSpriteNode)?.texture = LightTextures.glow(Theme.spike)
        }
    }

    /// A ring of light that runs outward when the colors change.
    func sendWave(seconds: Double) {
        let wave = SKShapeNode(path: circle(radius))
        wave.fillColor = .clear
        wave.strokeColor = Theme.dot
        wave.lineWidth = radius * Theme.ringWidth
        wave.alpha = 0.7
        wave.run(.sequence([
            .group([.scale(to: 1.45, duration: seconds), .fadeOut(withDuration: seconds)]),
            .removeFromParent()
        ]))
        addChild(wave)
    }

    /// Forgets the last run's sparks, spikes and effects.
    func reset() {
        clear(&sparkNodes)
        clear(&spikeNodes)
        effects.reset()
        killerMarker.isHidden = true
    }

    /// `lane` runs from 1 (outside) to -1 (inside) so the dot glides across the ring.
    func show(_ simulation: RingSimulation, lane: CGFloat) {
        // The ring warms up as the run gets harder.
        let color = Theme.ring(heat: simulation.ramp)
        ring.strokeColor = color
        ringGlow.forEach { $0.strokeColor = color }

        sync(&sparkNodes, with: simulation.sparks) { makeSpark($0) }
        sync(&spikeNodes, with: simulation.spikes) { makeSpike($0) }
        dot.position = Theme.point(simulation.travel, distance: radius * (1 + lane * Theme.laneOffset))
        dot.alpha = simulation.isOver ? 0.55 : 1
        dotGlow.position = dot.position
        dotGlow.isHidden = simulation.isOver
        if simulation.isOver { effects.hideTrail() }
    }

    /// Circles and blinks the spike that ended the run.
    func highlight(_ killer: Spike) {
        let side: CGFloat = killer.isInside ? -1 : 1
        killerMarker.position = Theme.point(killer.travel, distance: radius * (1 + side * Theme.laneOffset))
        killerMarker.isHidden = false
        guard let shape = spikeNodes[killer.id]?.childNode(withName: Self.shapeName) as? SKShapeNode else { return }
        let white = SKAction.run { [weak shape] in shape?.fillColor = Theme.spark }
        let normal = SKAction.run { [weak shape] in shape?.fillColor = Theme.spike }
        let pause = SKAction.wait(forDuration: 0.12)
        shape.run(.repeat(.sequence([white, pause, normal, pause]), count: 3))
    }

    func shake(distance: CGFloat, seconds: Double) {
        let home = position
        let reach = radius * distance
        run(.sequence([
            .customAction(withDuration: seconds) { node, elapsed in
                let left = max(0, 1 - elapsed / CGFloat(seconds))
                let force = left * left * reach
                node.position = CGPoint(x: home.x + sin(elapsed * 95) * force, y: home.y + cos(elapsed * 80) * force)
            },
            .move(to: home, duration: 0)
        ]), withKey: "shake")
    }

    /// Ends a shake at once, so the ring can be placed again.
    func stopShaking(at home: CGPoint) {
        removeAction(forKey: "shake")
        position = home
    }

    // MARK: Shapes

    private static let shapeName = "shape"
    private static let glowName = "glow"

    private func makeSpark(_ spark: Spark) -> SKNode {
        let size = radius * Theme.sparkRadius
        let shape = polygon([
            CGPoint(x: 0, y: size), CGPoint(x: size, y: 0), CGPoint(x: 0, y: -size), CGPoint(x: -size, y: 0)
        ], color: Theme.spark)
        shape.setScale(0)
        shape.run(.scale(to: 1, duration: growSeconds))

        let side: CGFloat = spark.isInside ? -1 : 1
        let node = SKNode()
        node.position = Theme.point(spark.travel, distance: radius * (1 + side * Theme.laneOffset))
        node.addChild(LightTextures.light(Theme.spark, radius: radius * Theme.sparkGlowRadius, alpha: 0.45))
        node.addChild(shape)
        return node
    }

    /// Built pointing up from the ring's edge, then turned to its place.
    private func makeSpike(_ spike: Spike) -> SKNode {
        let side: CGFloat = spike.isInside ? -1 : 1
        let base = radius * (1 + side * Theme.spikeBase)
        let halfWidth = sin(Theme.spikeHalfDegrees * .pi / 180) * base
        let height = radius * (Theme.spikeHeight - Theme.spikeBase)
        let shape = polygon([
            CGPoint(x: -halfWidth, y: 0), CGPoint(x: 0, y: height), CGPoint(x: halfWidth, y: 0)
        ], color: Theme.spike)
        shape.yScale = 0
        shape.run(.scaleY(to: 1, duration: growSeconds))

        let glow = LightTextures.light(Theme.spike, radius: radius * Theme.spikeGlowRadius, alpha: 0.55)
        glow.name = Self.glowName
        glow.position = CGPoint(x: 0, y: radius * 0.085)

        let node = SKNode()
        node.position = Theme.point(spike.travel, distance: base)
        node.zRotation = -CGFloat(spike.travel * 2 * Double.pi) + (spike.isInside ? .pi : 0)
        node.addChild(glow)
        node.addChild(shape)
        return node
    }

    private func polygon(_ points: [CGPoint], color: SKColor) -> SKShapeNode {
        let path = CGMutablePath()
        path.addLines(between: points)
        path.closeSubpath()
        let shape = SKShapeNode(path: path)
        shape.name = Self.shapeName
        shape.fillColor = color
        shape.lineWidth = 0
        shape.zPosition = 1
        return shape
    }

    private func circle(_ size: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: -size, y: -size, width: size * 2, height: size * 2), transform: nil)
    }

    // MARK: Keeping nodes in step with the rules

    private func sync<Item: Identifiable>(
        _ nodes: inout [Int: SKNode],
        with items: [Item],
        make: (Item) -> SKNode
    ) where Item.ID == Int {
        let current = Set(items.map(\.id))
        for id in Array(nodes.keys) where !current.contains(id) {
            nodes.removeValue(forKey: id)?.removeFromParent()
        }
        for item in items where nodes[item.id] == nil {
            let node = make(item)
            node.zPosition = 1
            nodes[item.id] = node
            addChild(node)
        }
    }

    private func clear(_ nodes: inout [Int: SKNode]) {
        nodes.values.forEach { $0.removeFromParent() }
        nodes.removeAll()
    }
}
