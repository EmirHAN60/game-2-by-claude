# Aftermark

A one-tap arcade game for iPhone (iOS 17+, portrait), written in Swift and SpriteKit. "Aftermark" is a working title.

You circle a ring. A tap flips you between the outside and the inside. Every flip leaves a spike on the side you left, and every spark you miss becomes a spike on the side you are on. Each spike comes back once, one lap later. Touch one and the run ends.

**Current stage: Gate B, feel and polish.** Sound, haptics, glow, particles and translations are in. There are no ads or purchases yet.

## Run it

1. Open `Aftermark.xcodeproj` in Xcode 16 or newer. There is nothing else to install.
2. For the simulator, choose an iPhone and press Run.
3. For a real iPhone, select the Aftermark target, open **Signing & Capabilities**, choose your own team, and change the **Bundle Identifier** from `com.example.aftermark` to one you own. Then press Run.

The browser version is `Web/index.html`. Open it in any browser and click, tap or press Space.

## Files

| Path | What it holds |
| --- | --- |
| `Sources/Config/GameConfig.swift` | Every number that shapes the game |
| `Sources/Config/Theme.swift` | Colors and proportions |
| `Sources/Core/` | The rules, with no drawing code |
| `Sources/Rendering/` | The ring, dot, sparks, spikes, glow, particles and text |
| `Sources/Audio/` | Computed sounds, with no audio files |
| `Sources/Localization/L10n.swift` | Every text the player sees |
| `Resources/Localizable.xcstrings` | The translations |
| `Sources/App/` | App start, input, haptics and the game loop |
| `Web/index.html` | The same game for the browser |
| `.github/` | Automatic build and rule checks on GitHub's Macs |

`GameConfig.swift` and `CONFIG` in `Web/index.html` hold the same numbers. Change both, then record the runs in `.github/checks/recorded-runs.txt` again, because they depend on those numbers.

## Sound, haptics and motion

- Sound follows the ring/silent switch and leaves the player's own music running.
- Haptics can only be felt on a real iPhone. The simulator has none.
- With Reduce Motion on, the ring does not shake and the score does not bounce.

## Languages

English, Turkish, German, Spanish, French, Brazilian Portuguese and Japanese. The game follows the device's language and falls back to English. A native speaker has not checked the translations. The browser version holds the same texts in `TEXTS`.

## Two rules that keep it fair

- A spike never forms close to one on the other side, so the ring is never walled off. A quick double tap therefore leaves one spike, not two.
- A spark appears only where a safe route to it exists.

## AdMob

There are no ads in this stage. The AdMob setup and the steps to swap in real IDs come with Gate C.

## Playtest checklist

Hand the phone to someone new and say nothing.

- [ ] **Understood without help:** they tap on purpose within 10 seconds, and realize the spikes are their own by the third run.
- [ ] **Clear reason for losing:** asked "why did you lose?", they name their own tap or a missed spark.
- [ ] **Immediate replay:** they restart without being asked at least 3 times in a row.
- [ ] **Noticeable skill gain:** the best of runs 8 to 10 beats the best of runs 1 to 3.
