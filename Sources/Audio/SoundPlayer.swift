import AVFoundation
import OSLog

/// Plays the computed sounds. If audio is not available, the game stays silent and keeps working.
@MainActor
final class SoundPlayer {
    private let engine = AVAudioEngine()
    private var voices: [AVAudioPlayerNode] = []
    private var buffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var nextVoice = 0
    private var lastStart = -Double.infinity
    private let log = Logger(subsystem: "Aftermark", category: "sound")

    /// Computes the sounds in the background, then starts the audio engine.
    func prepare() {
        Task {
            let samples = await Task.detached(priority: .userInitiated) {
                Dictionary(uniqueKeysWithValues: SoundEffect.all.map { ($0, SoundSynth.samples(for: $0)) })
            }.value
            connect(samples)
        }
    }

    func play(_ effect: SoundEffect) {
        guard let buffer = buffers[effect], startIfNeeded() else { return }
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.scheduleBuffer(buffer, at: nil, options: .interrupts)
        voice.play()
    }

    private func connect(_ samples: [SoundEffect: [Float]]) {
        // Ambient follows the ring/silent switch and leaves the player's own music running.
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
        } catch {
            log.error("Audio session: \(error.localizedDescription)")
        }
        let output = engine.outputNode.outputFormat(forBus: 0)
        guard output.sampleRate > 0, output.channelCount > 0,
              let format = AVAudioFormat(standardFormatWithSampleRate: SoundSynth.sampleRate, channels: 1) else {
            log.info("No audio output, playing without sound")
            return
        }
        voices = (0..<8).map { _ in
            let voice = AVAudioPlayerNode()
            engine.attach(voice)
            engine.connect(voice, to: engine.mainMixerNode, format: format)
            return voice
        }
        buffers = samples.compactMapValues { makeBuffer($0, format: format) }
        if startIfNeeded() { log.info("Sound ready") }
    }

    /// Phone calls and new headphones can stop the engine. This starts it again, at most once a second.
    private func startIfNeeded() -> Bool {
        if engine.isRunning { return true }
        let now = ProcessInfo.processInfo.systemUptime
        guard !voices.isEmpty, now - lastStart > 1 else { return false }
        lastStart = now
        do {
            try engine.start()
        } catch {
            log.error("Sound did not start: \(error.localizedDescription)")
        }
        return engine.isRunning
    }

    private func makeBuffer(_ samples: [Float], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let length = AVAudioFrameCount(samples.count)
        guard length > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length),
              let channel = buffer.floatChannelData?[0] else { return nil }
        for (index, sample) in samples.enumerated() { channel[index] = sample }
        buffer.frameLength = length
        return buffer
    }
}
