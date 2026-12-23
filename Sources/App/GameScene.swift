import SpriteKit
import UIKit

/// Turns taps and time into game steps, and shows, plays and vibrates the result.
final class GameScene: SKScene {
    private enum Phase {
        case ready
        case playing
        case paused
        case over
        /// An ad or a purchase is on screen.
        case waiting
    }

    /// Height of the status bar area, which the menu button stays clear of.
    var topInset: CGFloat = 0 {
        didSet { placeMenuButton() }
    }

    private let config: GameConfig
    private let field: PlayfieldNode
    private let hud = HUDNode()
    private let sound = SoundPlayer()
    private let haptics = Haptics()
    private let saved: SavedValues
    private let monetization: Monetization
    private let offerButton = PillButton()
    private let skipButton = PillButton()
    private let menuButton = SKSpriteNode()

    private var simulation: RingSimulation
    private var phase = Phase.ready
    private var best: Int
    private var isNewBest = false
    private var hasFlipped = false
    private var hasContinued = false
    /// Remembers that a video was offered after this run, even if it expires while the player decides.
    private var wasOffered = false
    private var pauseMessage = ""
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
        let saved = SavedValues()
        self.saved = saved
        monetization = Monetization(game: config, identifiers: .current, saved: saved)
        best = saved.best
        simulation = RingSimulation(config: config, seed: UInt32.random(in: .min ... .max))
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = Theme.ground
        addChild(field)
        addChild(hud)
        addChild(offerButton)
        addChild(skipButton)
        addChild(menuButton)
        prepareMenuButton()
        layoutNodes()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The scene is created in code")
    }

    override func didMove(to view: SKView) {
        sound.prepare()
        haptics.prepare()
        monetization.store.onChange = { [weak self] in self?.refresh() }
        monetization.consent.onQuestionReady = { [weak self] in
            guard let self, phase == .ready else { return }
            askForConsent()
        }
        monetization.start()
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
        let middle = CGPoint(x: size.width / 2, y: size.height * 0.58)
        field.stopShaking(at: middle)
        hud.position = middle
        placeMenuButton()
        field.layout(radius: radius)
        hud.layout(radius: radius, maxWidth: size.width - 32)
        refresh()
        if let killer = simulation.killer { field.highlight(killer) }
    }

    // MARK: Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let place = touches.first?.location(in: self), pressButton(at: place) { return }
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
            // Next to an offer, only its two buttons work, so nobody skips by accident.
            if overTime >= config.retryDelay && !isVideoOffered { retry() }
        case .waiting:
            return
        }
        refresh()
    }

    private func pressButton(at place: CGPoint) -> Bool {
        guard let presenter = view?.window?.rootViewController, presenter.presentedViewController == nil else { return false }
        guard phase == .ready || (phase == .over && overTime >= config.retryDelay) else { return false }
        let menu = GameMenu(monetization: monetization, presenter: presenter)
        if !menuButton.isHidden, menuButton.frame.insetBy(dx: -14, dy: -14).contains(place) {
            menu.show()
            return true
        }
        if skipButton.isHit(at: place) {
            retry()
            refresh()
            return true
        }
        guard offerButton.isHit(at: place) else { return false }
        if phase == .over { watchVideo(from: presenter) } else { menu.buy() }
        return true
    }

    @objc private func appWillResignActive() {
        guard phase == .playing else { return }
        phase = .paused
        pauseMessage = L10n.paused
        refresh()
    }

    // MARK: Running

    private func start(seed: UInt32 = .random(in: .min ... .max)) {
        simulation = RingSimulation(config: config, seed: seed)
        updateColors()
        field.reset()
        lane = 1
        leftover = 0
        streak = 0
        hasContinued = false
        wasOffered = false
        phase = .playing
        sound.play(.start)
        haptics.prepare()
    }

    /// Picks the colors that belong to the score.
    private func updateColors() {
        Theme.palette = Palette.all[simulation.score / config.pointsPerPalette % Palette.all.count]
        field.recolor()
    }

    // MARK: Between runs

    /// Skipping the video brings a short ad, when one is loaded and the last one was long enough ago.
    private func retry() {
        guard let presenter = view?.window?.rootViewController else { return start() }
        if monetization.consent.hasQuestion {
            showReady()
            askForConsent()
        } else if wasOffered && monetization.isInterstitialDue {
            phase = .waiting
            monetization.showInterstitial(from: presenter) { [weak self] in self?.showReady() }
        } else {
            start()
        }
    }

    private func showReady() {
        simulation = RingSimulation(config: config, seed: UInt32.random(in: .min ... .max))
        updateColors()
        field.reset()
        lane = 1
        phase = .ready
        monetization.store.loadProduct()
        refresh()
    }

    private func askForConsent() {
        guard let presenter = view?.window?.rootViewController, presenter.presentedViewController == nil else { return }
        monetization.consent.ask(from: presenter)
    }

    private func watchVideo(from presenter: UIViewController) {
        phase = .waiting
        hasContinued = true
        monetization.showVideo(from: presenter) { [weak self] isEarned in
            guard let self else { return }
            if isEarned { continueRun() } else { phase = .over }
            refresh()
        }
    }

    /// Waits for a tap, so the player is ready when the dot moves again.
    private func continueRun() {
        simulation.revive()
        field.reset()
        streak = 0
        leftover = 0
        phase = .paused
        pauseMessage = L10n.resume
    }

    private var isVideoOffered: Bool {
        phase == .over && !hasContinued && simulation.score >= config.continueMinimumScore && monetization.isVideoReady
    }

    // MARK: Buttons

    private func prepareMenuButton() {
        let symbol = UIImage(systemName: "gearshape.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 44))
        guard let image = symbol?.withTintColor(Theme.quietText, renderingMode: .alwaysOriginal) else { return }
        let drawn = UIGraphicsImageRenderer(size: image.size).image { _ in image.draw(at: .zero) }
        menuButton.texture = SKTexture(image: drawn)
        menuButton.size = CGSize(width: 24, height: 24 * image.size.height / image.size.width)
        menuButton.zPosition = 5
    }

    private func placeMenuButton() {
        menuButton.position = CGPoint(x: size.width - 34, y: size.height - max(topInset, 20) - 24)
    }

    private func showButtons() {
        menuButton.isHidden = phase != .ready && phase != .over
        let textSize = max(14, min(size.width * 0.36, size.height * 0.27) * 0.13)
        let room = size.width - 32
        let row = CGPoint(x: hud.position.x, y: hud.position.y - min(size.width * 0.36, size.height * 0.27) * 2.12)
        offerButton.position = row
        skipButton.isHidden = true
        if isVideoOffered {
            wasOffered = true
            let gap: CGFloat = 12
            skipButton.show(L10n.skip, textSize: textSize, maxWidth: room, isFilled: false)
            offerButton.show(L10n.watchVideo, textSize: textSize, maxWidth: room - gap - skipButton.size.width, isFilled: true)
            let left = row.x - (skipButton.size.width + gap + offerButton.size.width) / 2
            skipButton.position = CGPoint(x: left + skipButton.size.width / 2, y: row.y)
            offerButton.position.x = left + skipButton.size.width + gap + offerButton.size.width / 2
        } else if phase == .ready, let price = monetization.store.price {
            offerButton.show(L10n.removeAds(price: price), textSize: textSize, maxWidth: room, isFilled: false)
        } else {
            offerButton.isHidden = true
        }
    }

    // MARK: Time

    override func update(_ currentTime: TimeInterval) {
        let seconds = min(config.longestFrame, max(0, currentTime - (lastUpdate ?? currentTime)))
        lastUpdate = currentTime
        if phase == .over {
            overTime += seconds
            // A video can finish loading while the result is on screen.
            refresh()
            #if DEBUG
            finishReplay()
            #endif
        }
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
                if simulation.score % config.pointsPerPalette == 0 {
                    updateColors()
                    field.sendWave(seconds: config.waveSeconds)
                    sound.play(.start)
                }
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
        saved.best = best
        if isNewBest { sound.play(.newBest) }
        refresh()
        if let killer = simulation.killer { field.highlight(killer) }
        if !UIAccessibility.isReduceMotionEnabled {
            field.shake(distance: CGFloat(config.shakeDistance), seconds: config.shakeSeconds)
        }
    }

    private func refresh() {
        field.show(simulation, lane: lane)
        showButtons()
        switch phase {
        case .ready:
            hud.showReady(best: best)
        case .playing:
            hud.showPlaying(score: simulation.score, best: best, hint: hasFlipped ? "" : L10n.hint)
        case .paused:
            hud.showPlaying(score: simulation.score, best: best, hint: pauseMessage)
        case .over, .waiting:
            guard let killer = simulation.killer else { return }
            hud.showOver(
                score: simulation.score,
                best: best,
                isNewBest: isNewBest,
                killer: killer,
                secondsAgo: simulation.elapsed - killer.madeAt,
                canRetry: !isVideoOffered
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
        updateColors()
        refresh()
        // Freeze shortly after, so a screenshot catches the effects in motion.
        run(.sequence([.wait(forDuration: 0.2), .run { [weak self] in
            self?.view?.isPaused = true
        }]))
    }

    /// Does what the launch arguments ask for after the crash, as soon as the ads are loaded.
    private func finishReplay() {
        guard overTime > 1, let next = replay?.next, let presenter = view?.window?.rootViewController else { return }
        switch next {
        case .video:
            guard isVideoOffered else { return }
            watchVideo(from: presenter)
        case .ad:
            guard monetization.isInterstitialReady else { return }
            phase = .waiting
            monetization.showInterstitial(from: presenter) { [weak self] in self?.showReady() }
        case .revive:
            continueRun()
            refresh()
        }
        replay = nil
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
