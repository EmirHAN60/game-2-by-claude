import Foundation

// Replays runs recorded from the browser version and checks that the Swift rules give the same results.
let text = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
var failures = 0
var checked = 0
for line in text.split(separator: "\n") where !line.hasPrefix("#") {
    let parts = line.split(separator: ";", omittingEmptySubsequences: false).map(String.init)
    let taps = Set(parts[1].split(separator: ",").compactMap { Int($0) })
    var run = RingSimulation(config: .standard, seed: UInt32(parts[0])!)
    var steps = 0
    while steps < Int(parts[2])! && !run.isOver {
        if taps.contains(steps) { run.flip() }
        run.step()
        steps += 1
    }
    var result = [
        String(steps), String(run.score), run.killer?.cause.rawValue ?? "none",
        String(format: "%.6f", run.travel), String(run.spikes.count), String(run.sparks.count)
    ]
    checked += 1
    // A crashed run is brought back and left alone until it ends again.
    var stepsAfter = 0
    if run.isOver {
        run.revive()
        while !run.isOver && stepsAfter < 5000 {
            run.step()
            stepsAfter += 1
        }
        result += [String(stepsAfter), String(run.score)]
    } else {
        result += ["0", "0"]
    }
    if result != Array(parts[2...9]) {
        failures += 1
        print("Seed \(parts[0]) differs. Browser: \(parts[2...9].joined(separator: " ")). Swift: \(result.joined(separator: " "))")
    }
}
print("\(checked - failures) of \(checked) recorded runs match the browser version")

// Every sound must exist, stay within range and start and end in silence, so nothing clicks or distorts.
var badSounds = 0
for effect in SoundEffect.all {
    let samples = SoundSynth.samples(for: effect)
    let loudest = samples.reduce(Float(0)) { max($0, abs($1)) }
    let edges = max(abs(samples.first ?? 1), abs(samples.last ?? 1))
    if !(loudest > 0.2 && loudest <= 0.71 && edges < 0.001) || samples.contains(where: { !$0.isFinite }) {
        badSounds += 1
        print("Sound \(effect) is out of range: loudest \(loudest), edges \(edges)")
    }
}
print("\(SoundEffect.all.count - badSounds) of \(SoundEffect.all.count) sounds are in range")

// Ads need both enough runs and enough time.
var pacing = AdPacing(config: .standard, now: 1_000)
var pacingIsRight = !pacing.isAdDue(at: 9_000)
for _ in 0..<GameConfig.standard.runsBetweenAds { pacing.runFinished() }
pacingIsRight = pacingIsRight && !pacing.isAdDue(at: 1_179) && pacing.isAdDue(at: 1_180)
pacing.adShown(at: 1_180)
pacingIsRight = pacingIsRight && !pacing.isAdDue(at: 1_400)
print("Ad pacing is \(pacingIsRight ? "right" : "wrong")")
exit(failures == 0 && checked > 0 && badSounds == 0 && pacingIsRight ? 0 : 1)
