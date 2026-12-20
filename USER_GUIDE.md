# Open4ID Ads SDK for iOS — User Guide

Step-by-step integration for AdMob ads in an Open4ID-powered iOS game.

## 1. Configure AdMob in the Publisher Portal

1. Sign in to the Publisher Portal and open your application's settings.
2. Open the **Ads** tab and pick the environment.
3. Enable **AdMob — iOS**, paste the AdMob **app ID** (from the AdMob console:
   Apps → App settings) and the **unit IDs** for the formats you serve
   (banner, interstitial, rewarded — from Ad units; leave a field empty to
   not serve that format).
4. Optional: add **test device hashes** so your devices always receive test
   ads. The Google Mobile Ads SDK prints the hash for your device in the
   console ("Use this device id to register test devices"); paste one hash
   per line, at most 20.
5. Save. The configuration reaches the SDK through the client bootstrap
   (cached server-side, so changes appear within seconds).

## 2. Add the package

In Xcode: File → Add Package Dependencies… → enter
`https://github.com/open4id-community/ios-ads-sdk` (or add it to your
`Package.swift`):

```swift
dependencies: [
    .package(url: "https://github.com/open4id-community/ios-ads-sdk", from: "0.1.0"),
]
```

Select the `Open4IDAds` product. The package pulls in the Google Mobile Ads
SDK — games that do not serve ads should not add this package; the core
`Open4IDSDK` stays dependency-free.

## 3. Declare the AdMob app ID in Info.plist

The Google Mobile Ads SDK requires the app id at startup:

```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY</string>
```

Use the same value the Portal's Ads tab holds for iOS. A wrong or missing
value crashes at app start — the ads SDK's typed errors cannot intercept
this Google-side validation.

## 4. Configure and initialize

```swift
import Open4IDAds

func setupAds() async {
    do {
        // Standalone path (one cached bootstrap call):
        try await Open4IDAds.configure(
            appId: "app_…",                // Open4ID application id
            environment: "production",     // development | sandbox | production
            publicSdkKey: "sdk_pk_…",      // the app's public SDK key
            bundleId: Bundle.main.bundleIdentifier ?? "")
        try await Open4IDAds.initialize()
    } catch AdsError.disabled {
        // The Portal block is disabled: stay ad-free, no branching needed.
    } catch {
        // AdsError.bootstrap / .network — retry on next launch.
    }
}
```

Already bootstrapping through the core SDK? Hand over the parsed block
instead and skip the second network call:

```swift
try Open4IDAds.configure(with: adsBlockFromCoreBootstrap)
try await Open4IDAds.initialize()
```

## 5. Serve ads

### Banner

```swift
private var banner: BannerController?

func showBanner() throws {
    banner = try BannerController(rootViewController: self)
    banner?.view.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(banner!.view)
    NSLayoutConstraint.activate([
        banner!.view.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
        banner!.view.centerXAnchor.constraint(equalTo: view.centerXAnchor),
    ])
    banner?.load()
}
```

### Interstitial

```swift
func showInterstitial() async throws {
    let interstitial = try InterstitialController.make()
    try await interstitial.load()
    guard interstitial.isLoaded else { return }
    await interstitial.present(from: self)
}
```

### Rewarded

```swift
func showRewarded() async throws {
    let rewarded = try RewardedController.make()
    try await rewarded.load()
    guard rewarded.isLoaded else { return }
    rewarded.onReward = { type, amount in
        // Grant the reward (for example coins) to the player.
    }
    await rewarded.present(from: self)
}
```

## 6. Errors

| Error | Meaning | Typical handling |
|---|---|---|
| `AdsError.notConfigured` | `configure` never completed | Call configure before any controller. |
| `AdsError.disabled` | Portal block disabled (or platform off) | Treat as "no ads", keep playing. |
| `AdsError.notInitialized` | `initialize` never completed | Call initialize before serving. |
| `AdsError.formatNotConfigured(_:)` | No unit id for that format | Serve a different format or none. |
| `AdsError.bootstrap(_:)` | Bootstrap failed (code carried) | Retry next launch; never block gameplay. |
| `AdsError.network(_:)` | Transport failure | Retry next launch. |

## 7. Verifying on a device

1. **Simulator**: Google always serves test ads — no configuration needed.
2. **Real device**: run once; the console prints the device hash. Add it to
   the Portal's `test_devices` for the iOS platform and save.
3. Confirm "Test Ad" labels on banner, interstitial, and rewarded formats.
4. Flip the Portal block off and confirm every entry point throws
   `AdsError.disabled` and no ad loads.

## 8. Notes

- The SDK never gates gameplay on ads: every failure is a typed error the
  host catches.
- Revenue and impression reporting stays in the AdMob console; Open4ID does
  not collect ad metrics in this version.
- An Objective-C bridge for Cocos2d-x hosts is a planned follow-up.
