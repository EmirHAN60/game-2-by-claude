import Foundation

enum SoundEffect: Hashable {
    case flipOut
    case flipIn
    /// The number counts sparks in a row, starting at 0. Each one sounds a little higher.
    case spark(Int)
    case missedSpark
    case crash
    case start
    case newBest

    static var all: [SoundEffect] {
        [.flipOut, .flipIn, .missedSpark, .crash, .start, .newBest] + SoundSynth.sparkSteps.indices.map { .spark($0) }
    }
}

/// Computes every sound, so there are no audio files. The browser version uses the same recipes.
enum SoundSynth {
    static let sampleRate = 44_100.0
    /// Semitones above the first spark, one step for each spark in a row.
    static let sparkSteps = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]

    private enum Wave {
        case sine
        case triangle
        case noise
    }

    /// `start` and `end` are pitches in hertz, or brightness from 0 to 1 for noise.
    /// `decay` is the time after which about a third of the volume is left.
    private struct Layer {
        let wave: Wave
        let start: Double
        let end: Double
        var delay = 0.0
        let seconds: Double
        let decay: Double
        let level: Double
    }

    static func samples(for effect: SoundEffect) -> [Float] {
        switch effect {
        case .flipOut:
            return render([
                Layer(wave: .sine, start: 340, end: 560, seconds: 0.09, decay: 0.035, level: 1),
                Layer(wave: .noise, start: 0.5, end: 0.5, seconds: 0.02, decay: 0.008, level: 0.25)
            ], peak: 0.32)
        case .flipIn:
            return render([
                Layer(wave: .sine, start: 480, end: 280, seconds: 0.09, decay: 0.035, level: 1),
                Layer(wave: .noise, start: 0.3, end: 0.3, seconds: 0.02, decay: 0.008, level: 0.25)
            ], peak: 0.32)
        case .spark(let streak):
            let step = sparkSteps[min(max(streak, 0), sparkSteps.count - 1)]
            return render([
                Layer(wave: .sine, start: 587.33, end: 587.33, seconds: 0.32, decay: 0.09, level: 1),
                Layer(wave: .sine, start: 1_174.66, end: 1_174.66, seconds: 0.2, decay: 0.05, level: 0.4),
                Layer(wave: .triangle, start: 1_762, end: 1_762, seconds: 0.08, decay: 0.02, level: 0.2)
            ], peak: 0.34, pitch: pow(2, Double(step) / 12))
        case .missedSpark:
            return render([
                Layer(wave: .triangle, start: 196, end: 110, seconds: 0.22, decay: 0.08, level: 1),
                Layer(wave: .sine, start: 104, end: 82, seconds: 0.22, decay: 0.09, level: 0.7)
            ], peak: 0.4)
        case .crash:
            return render([
                Layer(wave: .sine, start: 240, end: 42, seconds: 0.55, decay: 0.2, level: 1),
                Layer(wave: .noise, start: 0.7, end: 0.05, seconds: 0.4, decay: 0.1, level: 1.1),
                Layer(wave: .triangle, start: 932, end: 311, seconds: 0.18, decay: 0.05, level: 0.35)
            ], peak: 0.7)
        case .start:
            return render([
                Layer(wave: .sine, start: 293.66, end: 293.66, seconds: 0.18, decay: 0.07, level: 1),
                Layer(wave: .sine, start: 440, end: 440, delay: 0.07, seconds: 0.26, decay: 0.09, level: 1)
            ], peak: 0.3)
        case .newBest:
            return render([
                Layer(wave: .sine, start: 587.33, end: 587.33, delay: 0.4, seconds: 0.3, decay: 0.1, level: 1),
                Layer(wave: .sine, start: 739.99, end: 739.99, delay: 0.49, seconds: 0.3, decay: 0.1, level: 1),
                Layer(wave: .sine, start: 880, end: 880, delay: 0.58, seconds: 0.3, decay: 0.1, level: 1),
                Layer(wave: .sine, start: 1_174.66, end: 1_174.66, delay: 0.67, seconds: 0.55, decay: 0.18, level: 1)
            ], peak: 0.4)
        }
    }

    private static func render(_ layers: [Layer], peak: Double, pitch: Double = 1) -> [Float] {
        let total = layers.map { $0.delay + $0.seconds }.max() ?? 0
        var mix = [Double](repeating: 0, count: Int(total * sampleRate))
        for layer in layers { add(layer, pitch: pitch, to: &mix) }
        let loudest = mix.reduce(0) { max($0, abs($1)) }
        guard loudest > 0 else { return [] }
        return mix.map { Float($0 / loudest * peak) }
    }

    private static func add(_ layer: Layer, pitch: Double, to mix: inout [Double]) {
        let first = Int(layer.delay * sampleRate)
        var random = SeededRandom(seed: 77)
        var turn = 0.0
        var smooth = 0.0
        for index in 0..<Int(layer.seconds * sampleRate) where first + index < mix.count {
            let time = Double(index) / sampleRate
            let glide = layer.start + (layer.end - layer.start) * time / layer.seconds
            let value: Double
            switch layer.wave {
            case .noise:
                smooth += (random.next() * 2 - 1 - smooth) * glide
                value = smooth
            case .sine:
                turn = (turn + glide * pitch / sampleRate).truncatingRemainder(dividingBy: 1)
                value = sin(2 * Double.pi * turn)
            case .triangle:
                turn = (turn + glide * pitch / sampleRate).truncatingRemainder(dividingBy: 1)
                value = 4 * abs(turn - 0.5) - 1
            }
            // The short ramps at both ends avoid clicks.
            let fadeIn = min(time / 0.002, 1)
            let fadeOut = min((layer.seconds - time) / 0.006, 1)
            mix[first + index] += value * layer.level * exp(-time / layer.decay) * fadeIn * fadeOut
        }
    }
}
