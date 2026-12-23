import SpriteKit

/// Draws the ring and everything on it.
final class PlayfieldNode: SKNode {
    private let ring = SKShapeNode()
    private let dot = SKShapeNode()
    private let killerMarker = SKShapeNode()
    private var sparkNodes: [Int: SKShapeNode] = [:]
    private var spikeNodes: [Int: SKShapeNode] = [:]
    private var radius: CGFloat = 1

    override init() {
        super.init()
        ring.strokeColor = Theme.ring
        ring.fillColor = .clear
        dot.fillColor = Theme.dot
        dot.lineWidth = 0
        dot.zPosition = 3
        killerMarker.strokeColor = Theme.spark
        killerMarker.fillColor = .clear
        killerMarker.lineWidth = 2
        killerMarker.zPosition = 4
        killerMarker.isHidden = true
        addChild(ring)
        addChild(dot)
        addChild(killerMarker)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The playfield is created in code")
    }

    func layout(radius: CGFloat) {
        self.radius = radius
        ring.path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
        ring.lineWidth = radius * Theme.ringWidth
        dot.path = circle(radius * Theme.dotRadius)
        killerMarker.path = circle(radius * Theme.markerRadius)
        clear(&sparkNodes)
        clear(&spikeNodes)
    }

    /// `lane` runs from 1 (outside) to -1 (inside) so the dot glides across the ring.
    func show(_ simulation: RingSimulation, lane: CGFloat) {
        sync(&sparkNodes, with: simulation.sparks) { makeSpark($0) }
        sync(&spikeNodes, with: simulation.spikes) { makeSpike($0) }
        dot.position = point(simulation.travel, distance: radius * (1 + lane * Theme.laneOffset))
        dot.alpha = simulation.isOver ? 0.55 : 1
        if simulation.killer == nil { killerMarker.isHidden = true }
    }

    /// Circles and blinks the spike that ended the run.
    func point(at killer: Spike) {
        let side: CGFloat = killer.isInside ? -1 : 1
        killerMarker.position = point(killer.travel, distance: radius * (1 + side * Theme.laneOffset))
        killerMarker.isHidden = false
        guard let node = spikeNodes[killer.id] else { return }
        node.zPosition = 2
        let white = SKAction.run { node.fillColor = Theme.spark }
        let normal = SKAction.run { node.fillColor = Theme.spike }
        let pause = SKAction.wait(forDuration: 0.12)
        node.run(.repeat(.sequence([white, pause, normal, pause]), count: 3))
    }

    // MARK: Shapes

    private func makeSpark(_ spark: Spark) -> SKShapeNode {
        let size = radius * Theme.sparkRadius
        let path = CGMutablePath()
        path.addLines(between: [
            CGPoint(x: 0, y: size), CGPoint(x: size, y: 0), CGPoint(x: 0, y: -size), CGPoint(x: -size, y: 0)
        ])
        path.closeSubpath()
        let node = SKShapeNode(path: path)
        node.fillColor = Theme.spark
        node.lineWidth = 0
        node.zPosition = 1
        let side: CGFloat = spark.isInside ? -1 : 1
        node.position = point(spark.travel, distance: radius * (1 + side * Theme.laneOffset))
        return node
    }

    private func makeSpike(_ spike: Spike) -> SKShapeNode {
        let side: CGFloat = spike.isInside ? -1 : 1
        let half = Double(Theme.spikeHalfDegrees) / 360
        let base = radius * (1 + side * Theme.spikeBase)
        let path = CGMutablePath()
        path.addLines(between: [
            point(spike.travel - half, distance: base),
            point(spike.travel, distance: radius * (1 + side * Theme.spikeHeight)),
            point(spike.travel + half, distance: base)
        ])
        path.closeSubpath()
        let node = SKShapeNode(path: path)
        node.fillColor = Theme.spike
        node.lineWidth = 0
        node.zPosition = 1
        return node
    }

    private func circle(_ size: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: -size, y: -size, width: size * 2, height: size * 2), transform: nil)
    }

    /// Travel 0 is the top of the ring, and travel grows clockwise.
    private func point(_ travel: Double, distance: CGFloat) -> CGPoint {
        let angle = CGFloat(travel * 2 * Double.pi)
        return CGPoint(x: sin(angle) * distance, y: cos(angle) * distance)
    }

    // MARK: Keeping nodes in step with the rules

    private func sync<Item: Identifiable>(
        _ nodes: inout [Int: SKShapeNode],
        with items: [Item],
        make: (Item) -> SKShapeNode
    ) where Item.ID == Int {
        let current = Set(items.map(\.id))
        for id in Array(nodes.keys) where !current.contains(id) {
            nodes.removeValue(forKey: id)?.removeFromParent()
        }
        for item in items where nodes[item.id] == nil {
            let node = make(item)
            nodes[item.id] = node
            addChild(node)
        }
    }

    private func clear(_ nodes: inout [Int: SKShapeNode]) {
        nodes.values.forEach { $0.removeFromParent() }
        nodes.removeAll()
    }

    /// Forgets the last run's sparks and spikes.
    func reset() {
        clear(&sparkNodes)
        clear(&spikeNodes)
    }
}
