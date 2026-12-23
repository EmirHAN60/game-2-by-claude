# Aftermark

A one-tap arcade game for iPhone (iOS 17+, portrait), written in Swift and SpriteKit. "Aftermark" is a working title.

You circle a ring. A tap flips you between the outside and the inside. Every flip leaves a spike on the side you left, and every spark you miss becomes a spike on the side you are on. Each spike comes back once, one lap later. Touch one and the run ends.

**Current stage: Gate C, ads and release preparation.** The game is complete with test ads and a test purchase. Real IDs, signing and the App Store page are still to do.

## Run it

1. Open `Aftermark.xcodeproj` in Xcode 16 or newer. The first time, wait until Xcode has downloaded Google's ads package. This needs a connection.
2. For the simulator, choose an iPhone and press Run.
3. For a real iPhone, select the Aftermark target, open **Signing & Capabilities**, choose your own team, and change the **Bundle Identifier** from `com.example.aftermark` to one you own. Then press Run.

Started from Xcode, purchases are fake and free, and ads are Google's test ads.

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
| `Sources/Services/` | Consent, ads and the Remove Ads purchase |
| `Config/` | `Info.plist` with all IDs, and the fake store for Xcode |
| `Tests/` | Buys, refunds and restores Remove Ads in the fake store |
| `Web/index.html` | The same game for the browser |
| `.github/` | Automatic build and rule checks on GitHub's Macs |

`GameConfig.swift` and `CONFIG` in `Web/index.html` hold the same numbers. Change both, then record the runs in `.github/checks/recorded-runs.txt` again, because they depend on those numbers.

## Sound, haptics and motion

- Sound follows the ring/silent switch and leaves the player's own music running.
- Haptics can only be felt on a real iPhone. The simulator has none.
- With Reduce Motion on, the ring does not shake and the score does not bounce.

## Languages

English, Turkish, German, Spanish, French, Brazilian Portuguese and Japanese. The game follows the device's language and falls back to English. A native speaker has not checked the translations. The browser version holds the same texts in `TEXTS`.

## Colors

Every 10 points the dot, spikes and ring move on to the next of 5 color sets. The sets are in `Sources/Config/Palette.swift`, and the browser version has the same ones in `PALETTES`.

## Two rules that keep it fair

- A spike never forms close to one on the other side, so the ring is never walled off. A quick double tap therefore leaves one spike, not two.
- A spark appears only where a safe route to it exists.

## Ads and Remove Ads

- After a crash with 5 points or more, the player can watch a video and continue, once per run. The offer appears only when a video has loaded.
- Next to the offer is a **Skip** button. Skipping shows a short ad when one is loaded, but never two ads within a minute. That minute is `secondsBetweenAds` in `GameConfig.swift`. Google decides how long each ad runs and when it can be closed.
- **Remove ads** is a one-time purchase. It removes the ad after Skip. The videos stay, because the player chooses them.
- The gear has Remove ads, Restore purchases and, where the law requires it, Privacy choices.
- Without a connection there are no offers and no ads, and the game works as usual.
- The browser version shows pretend ads and a pretend purchase, with a button that brings the ads back.

## Go live

The project ships with Google's public test ad IDs and a placeholder product ID. Nobody earns money until you swap them. All IDs are in **`Config/Info.plist`**. The ad income and App Store sales go to whoever owns the AdMob and App Store Connect accounts.

### 1. Bundle ID and signing

Choose your **Team** in **Signing & Capabilities** and replace `com.example.aftermark` with your own bundle ID. Register the same ID when you create the app in [App Store Connect](https://appstoreconnect.apple.com).

### 2. AdMob

1. In [AdMob](https://admob.google.com), add an iOS app and create two ad units: one **Interstitial** and one **Rewarded**.
2. Replace these values in `Config/Info.plist`:

| Key | Test value to replace | Looks like |
| --- | --- | --- |
| `GADApplicationIdentifier` | `ca-app-pub-3940256099942544~1458002511` | App ID, with a `~` |
| `AftermarkMonetization > InterstitialAdUnitID` | `ca-app-pub-3940256099942544/4411468910` | Ad unit ID, with a `/` |
| `AftermarkMonetization > RewardedAdUnitID` | `ca-app-pub-3940256099942544/1712485313` | Ad unit ID, with a `/` |

3. In AdMob under **Privacy & messaging**, publish a European regulations message. The game asks for consent where it is required. Until the message exists, players there may see no ads.
4. Never tap your own live ads. Register your iPhone as a [test device](https://developers.google.com/admob/ios/test-ads) first.

The app must always contain a valid `GADApplicationIdentifier`, or the ads SDK stops it at launch. To turn ads off, leave the two ad unit IDs empty.

### 3. Remove Ads

1. In App Store Connect, sign the **Paid Apps** agreement and add your bank and tax details.
2. Create one **Non-Consumable** in-app purchase and set its price. The placeholder price is $2.99.
3. Put its product ID in `Config/Info.plist` under `AftermarkMonetization > RemoveAdsProductID`, in `Config/Aftermark.storekit`, and in `Tests/RemoveAdsStoreTests.swift`.
4. Test with a **Sandbox** Apple Account on a real iPhone. For that, set **Product > Scheme > Edit Scheme > Run > Options > StoreKit Configuration** to **None**.

### 4. Before you submit

- Choose the final name and check that it is free on the App Store and as a trademark. "Aftermark" has not been checked. The name is in the target's **Display Name** and in `HUDNode.swift`.
- Fill in **App Privacy** in App Store Connect. AdMob collects data, so follow [Google's list](https://developers.google.com/admob/ios/privacy/data-disclosure).
- Add a privacy policy link. Apple requires one.
- Submit the in-app purchase together with the first version.

## What was checked

On 23 December 2026, on GitHub's Mac with Xcode 26.3:

- The simulator build and the unsigned release build for iPhone succeeded.
- All 25 recorded runs ended exactly as in the browser version.
- The tests bought, refunded and restored Remove Ads in Xcode's fake store.
- Google's test video and short test ad opened in the simulator. A test command opened them, not a finger on the buttons.

Not checked: anything on a real iPhone, including touch, haptics, sound by ear and ads. Real ad IDs, a real purchase, an App Store upload and the difficulty for real players are also untested.

## Playtest checklist

Hand the phone to someone new and say nothing.

- [ ] **Understood without help:** they tap on purpose within 10 seconds, and realize the spikes are their own by the third run.
- [ ] **Clear reason for losing:** asked "why did you lose?", they name their own tap or a missed spark.
- [ ] **Immediate replay:** they restart without being asked at least 3 times in a row.
- [ ] **Noticeable skill gain:** the best of runs 8 to 10 beats the best of runs 1 to 3.
