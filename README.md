# Open4ID Ads SDK for iOS

AdMob serving for games that use Open4ID: the SDK reads the public `ads`
configuration from the Core API client bootstrap and drives the Google Mobile
Ads SDK (banner, interstitial, rewarded).

This package is **separate** from `Open4IDSDK` on purpose: it is the one
package that carries the `GoogleMobileAds` dependency, so only games that
actually serve ads compile it. Auth-only hosts that never add this package
are unaffected.

## Requirements

- iOS 16+
- Swift 5.9 / Xcode with an iOS simulator or device
- An Open4ID application with a public SDK key and the Ads tab configured
  (AdMob app ID and at least one ad unit id)

## Installation

```swift
dependencies: [
    .package(url: "https://github.com/open4id-community/ios-ads-sdk", from: "0.1.0"),
]
```

Add the `Open4IDAds` product to your app target. The package serves a
prebuilt XCFramework from this repository's GitHub Release and resolves the
`GoogleMobileAds` dependency automatically.

The host must also carry the AdMob application id in its `Info.plist`
(`GADApplicationIdentifier`) — the value equals the Portal's AdMob app ID for
iOS. The Google Mobile Ads SDK validates it at startup.

## Quick start

```swift
// Standalone: the SDK fetches the `ads` block itself (one cached call).
let configuration = try await Open4IDAds.configure(
    appId: "app_…", environment: "production",
    publicSdkKey: "sdk_pk_…", bundleId: Bundle.main.bundleIdentifier!)
try await Open4IDAds.initialize()
```

Hosts that already bootstrap through the core SDK can hand over the parsed
`ads` block instead (no second network call):

```swift
try Open4IDAds.configure(with: adsConfiguration)
try await Open4IDAds.initialize()
```

Every entry point throws `AdsError.disabled` when the Portal block says
disabled — the host code path stays uniform.

## Serving ads

```swift
// Banner
let banner = try BannerController(rootViewController: self)
view.addSubview(banner.view)
banner.load()

// Interstitial
let interstitial = try InterstitialController.make()
try await interstitial.load()
if interstitial.isLoaded { await interstitial.present(from: self) }

// Rewarded
let rewarded = try RewardedController.make()
try await rewarded.load()
rewarded.onReward = { format, amount in /* grant the reward */ }
if rewarded.isLoaded { await rewarded.present(from: self) }
```

Controllers fail fast with typed errors (`AdsError.notConfigured`,
`.disabled`, `.notInitialized`, `.formatNotConfigured(_:)`) before touching
the Google Mobile Ads SDK.

## Testing

Google serves test ads automatically on simulators. For physical devices,
register the device hash the SDK prints in logs ("Use this device id to
register test devices") in the Portal's Ads tab (`test_devices`); the ads SDK
applies the list before initialization.

## Example and distribution

- [USER_GUIDE.md](USER_GUIDE.md) — step-by-step integration from the
  Publisher Portal's **Ads** tab to a served ad.
- [examples/ios-ads-minimal](examples/ios-ads-minimal/README.md) — runnable
  iOS sample consuming this package.
- `SHA256SUMS` — checksum of the XCFramework release asset pinned by
  `Package.swift`.

This repository distributes the prebuilt XCFramework; Swift sources and unit
tests stay in the private Open4ID repository.
