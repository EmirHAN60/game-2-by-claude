import SpriteKit

/// The dot's trail and the short bursts of particles.
final class EffectsNode: SKNode {
    private struct TrailPoint {
        let travel: Double
        let lane: CGFloat
        let time: Double
    }

    private let trailSeconds: Double
    private var trail: [TrailPoint] = []
    private let trailNodes: [SKSpriteNode]
    private let particles = SKNode()
    private var radius: CGFloat = 1

    init(trailSeconds: Double) {
        self.trailSeconds = trailSeconds
        trailNodes = (0..<14).map { _ in
            let node = SKSpriteNode(texture: LightTextures.disc)
            node.colorBlendFactor = 1
            node.isHidden = true
            return node
        }
        super.init()
        trailNodes.forEach(addChild)
        particles.zPosition = 6
        addChild(particles)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Effects are created in code")
    }

    func layout(radius: CGFloat) {
        self.radius = radius
        recolor()
        reset()
    }

    func recolor() {
        trailNodes.forEach { $0.color = Theme.dot }
    }

    func reset() {
        trail.removeAll()
        particles.removeAllChildren()
        hideTrail()
    }

    func hideTrail() {
        trailNodes.forEach { $0.isHidden = true }
    }

    // MARK: Trail

    func follow(travel: Double, lane: CGFloat, time: Double) {
        trail.removeAll { time - $0.time >= trailSeconds }
        // A fixed spacing keeps the trail looking the same on 60 Hz and 120 Hz screens.
        if let last = trail.last, time - last.time < trailSeconds / Double(trailNodes.count) {
            show(at: time)
            return
        }
        trail.append(TrailPoint(travel: travel, lane: lane, time: time))
        if trail.count > trailNodes.count { trail.removeFirst() }
        show(at: time)
    }

    private func show(at time: Double) {
        for (index, node) in trailNodes.enumerated() {
            guard index < trail.count else {
                node.isHidden = true
                continue
            }
            let point = trail[index]
            let fresh = CGFloat(max(0, 1 - (time - point.time) / trailSeconds))
            let size = radius * Theme.sparkRadius * 2 * fresh
            node.isHidden = false
            node.alpha = 0.16 * fresh
            node.size = CGSize(width: size, height: size)
            node.position = Theme.point(point.travel, distance: radius * (1 + point.lane * Theme.laneOffset))
        }
    }

    // MARK: Particles

    /// `speed` is in ring radiuses per second.
    func burst(at event: RingEvent, count: Int, color: SKColor, speed: CGFloat, seconds: Double) {
        let side: CGFloat = event.isInside ? -1 : 1
        let origin = Theme.point(event.travel, distance: radius * (1 + side * Theme.laneOffset))
        let size = radius * Theme.particleRadius * 2
        for index in 0..<count {
            let direction = (CGFloat(index) + .random(in: 0...0.7)) / CGFloat(count) * 2 * .pi
            let life = seconds * .random(in: 0.7...1)
            // Particles start fast and slow down, so they cover about a third of speed times one second.
            let reach = radius * speed * .random(in: 0.4...1) * CGFloat(1 - exp(-3 * life)) / 3
            let node = SKSpriteNode(texture: LightTextures.disc, size: CGSize(width: size, height: size))
            node.color = color
            node.colorBlendFactor = 1
            node.position = origin
            let move = SKAction.moveBy(x: sin(direction) * reach, y: cos(direction) * reach, duration: life)
            move.timingMode = .easeOut
            node.run(.sequence([
                .group([move, .fadeOut(withDuration: life), .scale(to: 0.4, duration: life)]),
                .removeFromParent()
            ]))
            particles.addChild(node)
        }
    }
}
