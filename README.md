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
    .package(url: "https://github.com/open4id-community/ios-ads-sdk", from: "0.3.0"),
]
```

Add the `Open4IDAds` product to your app target. The package serves a
prebuilt XCFramework from this repository's GitHub Release and resolves the
`GoogleMobileAds` and `GoogleUserMessagingPlatform` dependencies
automatically (0.3.0 gathers GDPR/TCF v2.2 consent through Google's UMP SDK
before the Google Mobile Ads SDK starts — EU user consent policy).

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

## Objective-C hosts

The generated header exposes Objective-C facades with the same fail-fast
behavior and completion-handler APIs. SwiftPM hosts import the flattened
header with `#import <Open4IDAds-Swift.h>` (the package omits a shared
`module.modulemap` so hosts linking both `Open4IDSDK` and `Open4IDAds`
avoid the include-directory collision; direct XCFramework consumers can use
`@import Open4IDAds;` via the per-slice `Modules/module.modulemap`). Errors
are `NSError` values in the `Open4IDAds` domain; read the stable string code
from `userInfo[@"key"]` (`ads.not_configured`, `ads.disabled`,
`ads.not_initialized`, `ads.format_not_configured`,
`ads.bootstrap.<code>`, `ads.network`). Completion handlers run on the main
queue.

```objc
Open4IDAdsObjC configureWithAppId:environment:publicSdkKey:bundleId:completion:
// or ...endpoint:completion: for a custom Core API base
[Open4IDAdsObjC initializeWithCompletion:];
// Already hold the parsed bootstrap dictionary (no second network call):
[Open4IDAdsObjC configureWithBootstrapDictionary:bootstrap error:&error];
// ...or its ads block directly:
[Open4IDAdsObjC configureWithAdsDictionary:ads error:&error];

Open4IDAdsBannerObjC *banner =
    [[Open4IDAdsBannerObjC alloc] initWithRootViewController:self error:&error];
[banner load];

Open4IDAdsInterstitialObjC *interstitial =
    [Open4IDAdsInterstitialObjC makeWithError:&error];
[interstitial loadWithCompletion:^(NSError *error) { … }];
[interstitial presentFromViewController:self completion:^{ … }];

Open4IDAdsRewardedObjC *rewarded = [Open4IDAdsRewardedObjC makeWithError:&error];
rewarded.onReward = ^(NSString *format, NSInteger amount) { /* grant reward */ };
[rewarded loadWithCompletion:^(NSError *error) { … }];
[rewarded presentFromViewController:self completion:^{ … }];
```

See `USER_GUIDE.md` for the complete Objective-C sample.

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
