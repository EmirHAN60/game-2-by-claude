import SpriteKit
import UIKit

/// Turns taps and time into game steps, and shows, plays and vibrates the result.
final class GameScene: SKScene {
    private enum Phase {
        case ready
        case playing
        case paused
        case over
    }

    private let config: GameConfig
    private let field: PlayfieldNode
    private let hud = HUDNode()
    private let sound = SoundPlayer()
    private let haptics = Haptics()

    private var simulation: RingSimulation
    private var phase = Phase.ready
    private var best = 0
    private var isNewBest = false
    private var hasFlipped = false
    /// Sparks caught in a row. It only raises the pitch of the spark sound.
    private var streak = 0
    private var lane: CGFloat = 1
    private var clock = 0.0
    private var overTime = 0.0
    private var leftover = 0.0
    private var lastUpdate: TimeInterval?

    #if DEBUG
    private var replay: DebugReplay?
    private var replayStep = 0
    private var isSkippingAhead = false
    #endif

    init(config: GameConfig, size: CGSize) {
        self.config = config
        field = PlayfieldNode(config: config)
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
        sound.prepare()
        haptics.prepare()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
        #if DEBUG
        if let replay = DebugReplay.fromLaunchArguments() { begin(replay) }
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
        field.stopShaking(at: middle)
        hud.position = middle
        field.layout(radius: radius)
        hud.layout(radius: radius, maxWidth: size.width - 32)
        refresh()
        if let killer = simulation.killer { field.highlight(killer) }
    }

    // MARK: Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        switch phase {
        case .playing:
            simulation.flip()
            hasFlipped = true
            handleEvents()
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

    private func start(seed: UInt32 = .random(in: .min ... .max)) {
        simulation = RingSimulation(config: config, seed: seed)
        field.reset()
        lane = 1
        leftover = 0
        streak = 0
        phase = .playing
        sound.play(.start)
        haptics.prepare()
    }

    override func update(_ currentTime: TimeInterval) {
        let seconds = min(config.longestFrame, max(0, currentTime - (lastUpdate ?? currentTime)))
        lastUpdate = currentTime
        if phase == .over { overTime += seconds }
        guard phase == .playing else { return }
        advance(by: seconds)
        refresh()
    }

    private func advance(by seconds: Double) {
        clock += seconds
        leftover += seconds
        while leftover >= config.stepSeconds && phase == .playing {
            leftover -= config.stepSeconds
            #if DEBUG
            tapForReplay()
            #endif
            simulation.step()
            handleEvents()
            if simulation.isOver { finish() }
        }
        let target: CGFloat = simulation.isInside ? -1 : 1
        let move = CGFloat(2 * seconds / config.flipSeconds)
        lane += max(-move, min(move, target - lane))
        if phase == .playing { field.effects.follow(travel: simulation.travel, lane: lane, time: clock) }
    }

    private func handleEvents() {
        let events = simulation.takeEvents()
        #if DEBUG
        if isSkippingAhead { return }
        #endif
        for event in events {
            switch event.kind {
            case .flip:
                sound.play(event.isInside ? .flipIn : .flipOut)
                haptics.flip()
            case .spark:
                sound.play(.spark(min(streak, SoundSynth.sparkSteps.count - 1)))
                haptics.spark()
                streak += 1
                if !UIAccessibility.isReduceMotionEnabled { hud.popScore() }
                field.effects.burst(at: event, count: 8, color: Theme.spark, speed: 0.9, seconds: 0.35)
            case .missedSpark:
                streak = 0
                sound.play(.missedSpark)
                haptics.missedSpark()
            case .crash:
                sound.play(.crash)
                haptics.crash()
                field.effects.burst(at: event, count: 14, color: Theme.dot, speed: 1.7, seconds: 0.6)
                field.effects.burst(at: event, count: 8, color: Theme.spike, speed: 1.2, seconds: 0.6)
            }
        }
    }

    private func finish() {
        phase = .over
        overTime = 0
        isNewBest = simulation.score > best
        best = max(best, simulation.score)
        if isNewBest { sound.play(.newBest) }
        refresh()
        if let killer = simulation.killer { field.highlight(killer) }
        if !UIAccessibility.isReduceMotionEnabled {
            field.shake(distance: CGFloat(config.shakeDistance), seconds: config.shakeSeconds)
        }
    }

    private func refresh() {
        field.show(simulation, lane: lane)
        switch phase {
        case .ready:
            hud.showReady(best: best)
        case .playing:
            hud.showPlaying(score: simulation.score, best: best, hint: hasFlipped ? "" : L10n.hint)
        case .paused:
            hud.showPlaying(score: simulation.score, best: best, hint: L10n.paused)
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
    // MARK: Recorded runs, for automatic checks

    private func begin(_ replay: DebugReplay) {
        self.replay = replay
        replayStep = 0
        hasFlipped = true
        start(seed: replay.seed)
        guard let stopStep = replay.stopStep else { return }
        while replayStep < stopStep && phase == .playing {
            // Only the last moments show and play their effects.
            isSkippingAhead = replayStep < stopStep - 10
            advance(by: config.stepSeconds)
        }
        isSkippingAhead = false
        refresh()
        // Freeze shortly after, so a screenshot catches the effects in motion.
        run(.sequence([.wait(forDuration: 0.2), .run { [weak self] in
            self?.phase = self?.phase == .playing ? .paused : .over
            self?.isPaused = true
        }]))
    }

    private func tapForReplay() {
        guard let replay else { return }
        if replay.taps.contains(replayStep) {
            simulation.flip()
            handleEvents()
        }
        replayStep += 1
    }
    #endif
}
