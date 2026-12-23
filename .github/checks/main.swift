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
    let result = [
        String(steps), String(run.score), run.killer?.cause.rawValue ?? "none",
        String(format: "%.6f", run.travel), String(run.spikes.count), String(run.sparks.count)
    ]
    checked += 1
    if result != Array(parts[2...7]) {
        failures += 1
        print("Seed \(parts[0]) differs. Browser: \(parts[2...7].joined(separator: " ")). Swift: \(result.joined(separator: " "))")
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
exit(failures == 0 && checked > 0 && badSounds == 0 ? 0 : 1)
