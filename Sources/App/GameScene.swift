import SpriteKit
import UIKit

/// Turns taps and time into game steps, and shows the result.
final class GameScene: SKScene {
    private enum Phase {
        case ready
        case playing
        case paused
        case over
    }

    private let config: GameConfig
    private let field = PlayfieldNode()
    private let hud = HUDNode()

    private var simulation: RingSimulation
    private var phase = Phase.ready
    private var best = 0
    private var isNewBest = false
    private var hasFlipped = false
    private var lane: CGFloat = 1
    private var overTime = 0.0
    private var leftover = 0.0
    private var lastUpdate: TimeInterval?
    private var isFrozen = false

    init(config: GameConfig, size: CGSize) {
        self.config = config
        simulation = RingSimulation(config: config, seed: UInt32.random(in: .min ... .max))
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = Theme.ground
        addChild(field)
        addChild(hud)
        layoutNodes()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The scene is created in code")
    }

    override func didMove(to view: SKView) {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
        #if DEBUG
        if let replay = DebugReplay.fromLaunchArguments() { show(replay) }
        #endif
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layoutNodes()
    }

    private func layoutNodes() {
        let radius = min(size.width * 0.36, size.height * 0.27)
        guard radius > 0 else { return }
        let middle = CGPoint(x: size.width / 2, y: size.height * 0.53)
        field.position = middle
        hud.position = middle
        field.layout(radius: radius)
        hud.layout(radius: radius, maxWidth: size.width - 32)
        refresh()
        if let killer = simulation.killer { field.point(at: killer) }
    }

    // MARK: Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        switch phase {
        case .playing:
            simulation.flip()
            hasFlipped = true
        case .paused:
            phase = .playing
        case .ready:
            start()
        case .over:
            if overTime >= config.retryDelay { start() }
        }
        refresh()
    }

    @objc private func appWillResignActive() {
        guard phase == .playing else { return }
        phase = .paused
        refresh()
    }

    // MARK: Running

    private func start() {
        simulation = RingSimulation(config: config, seed: UInt32.random(in: .min ... .max))
        field.reset()
        lane = 1
        leftover = 0
        phase = .playing
    }

    override func update(_ currentTime: TimeInterval) {
        let seconds = min(config.longestFrame, max(0, currentTime - (lastUpdate ?? currentTime)))
        lastUpdate = currentTime
        guard !isFrozen else { return }

        if phase == .over { overTime += seconds }
        guard phase == .playing else { return }

        leftover += seconds
        while leftover >= config.stepSeconds && phase == .playing {
            leftover -= config.stepSeconds
            simulation.step()
            if simulation.isOver { finish() }
        }
        let target: CGFloat = simulation.isInside ? -1 : 1
        let move = CGFloat(2 * seconds / config.flipSeconds)
        lane += max(-move, min(move, target - lane))
        refresh()
    }

    private func finish() {
        phase = .over
        overTime = 0
        isNewBest = simulation.score > best
        best = max(best, simulation.score)
        refresh()
        if let killer = simulation.killer { field.point(at: killer) }
    }

    private func refresh() {
        field.show(simulation, lane: lane)
        switch phase {
        case .ready:
            hud.showReady(best: best)
        case .playing:
            hud.showPlaying(score: simulation.score, best: best, hint: hasFlipped ? "" : "Tap to switch sides")
        case .paused:
            hud.showPlaying(score: simulation.score, best: best, hint: "Paused. Tap to continue")
        case .over:
            guard let killer = simulation.killer else { return }
            hud.showOver(
                score: simulation.score,
                best: best,
                isNewBest: isNewBest,
                killer: killer,
                secondsAgo: simulation.elapsed - killer.madeAt
            )
        }
    }

    #if DEBUG
    /// Plays a recorded run at once and stops on its last step, for screenshots.
    private func show(_ replay: DebugReplay) {
        start()
        simulation = replay.play(config: config)
        hasFlipped = true
        lane = simulation.isInside ? -1 : 1
        isFrozen = true
        if simulation.isOver { finish() } else { refresh() }
    }
    #endif
}
