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
    .package(url: "https://github.com/open4id-community/ios-ads-sdk", from: "0.4.0"),
]
```

The SwiftPM host serves a prebuilt XCFramework and resolves the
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
// Consent-gated: gathers GDPR/TCF consent through Google's UMP SDK before
// the Google Mobile Ads SDK starts (EU user consent policy, EEA/UK).
try await Open4IDAds.initialize(from: viewController)
```

Hosts that already bootstrap through the core SDK can hand over the parsed
`ads` block instead (no second network call):

```swift
try Open4IDAds.configure(with: adsConfiguration)
try await Open4IDAds.initialize(from: viewController)
```

Consent queries stay host-readable: `Open4IDAds.consentStatus`
(`unknown | not_required | required | obtained`), `canRequestAds`,
`privacyOptionsRequired`, and `showPrivacyOptionsForm(from:)` for the
privacy settings entry point. Consent failures throw `AdsError` with an
`ads.consent.*` key.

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
[Open4IDAdsObjC initializeFromViewController:self completion:]; // UMP consent first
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

## Optional host bridge: `Open4IDAdsBridge`

The package also ships an optional, additive product for native hosts:
`Open4IDAdsBridge`. It owns the glue every game otherwise duplicates —
configuration, the ATT → UMP → Google Mobile Ads initialization sequence,
banner/interstitial/rewarded presentation, and a pending-action queue — and
reports through one semantic event callback. Hosts keep only their
configuration values and view-controller resolvers; hosts that prefer the
raw facade can ignore the product entirely (it changes nothing about
`Open4IDAds`).

```swift
// Select the `Open4IDAdsBridge` product instead of (or next to) `Open4IDAds`.
let bridge = Open4IDAdsBridge(
    presenterResolver: { topMostViewController() },
    rootViewControllerResolver: { window.rootViewController })
bridge.onEvent = { event, payload in /* ads.initialized, ads.error, … */ }

// Standalone configuration (fields stay host-owned; nothing is embedded):
bridge.configure(with: Open4IDAdsBridgeConfiguration(
    appId: "app_…", environment: "production",
    publicSdkKey: "sdk_pk_…", bundleId: Bundle.main.bundleIdentifier ?? "")) { _ in }
bridge.initialize { _ in } // ATT (gated/deferred) → UMP consent → GMA

bridge.showBanner(at: .bottom)   // safe-area layout; hideBanner()/removeBanner()
bridge.showInterstitial()
bridge.showRewarded()            // emits ads.rewardEarned + ads.dismissed
```

```objc
#import <Open4IDAdsBridge/Open4IDAdsBridge-Swift.h>

Open4IDAdsBridge *bridge =
    [[Open4IDAdsBridge alloc] initWithPresenterResolver:^UIViewController * _Nullable { … }
                                   rootViewControllerResolver:^UIViewController * _Nullable { … }];
bridge.onEvent = ^(NSString *event, NSDictionary<NSString *, id> *payload) { … };
[bridge configureWithConfiguration:configuration completion:^(NSError *error) { … }];
[bridge initializeWithCompletion:^(NSError *error) { … }];
// Or, when the app already holds the parsed bootstrap:
NSError *error = [bridge configureWithBootstrapDictionary:bootstrap];
```

Behavior highlights:

- One-time initialization sequence, retryable after failure: ATT is
  requested only when `NSUserTrackingUsageDescription` exists, the status is
  still `notDetermined`, and the app is active (deferred until active
  otherwise); then UMP consent and Google Mobile Ads start through
  `Open4IDAds`. Ad actions requested before initialization completes are
  queued and flushed in order on success; a failed sequence clears the
  queue, emits `ads.error`, and permits a retry.
- Errors keep the documented domains: `Open4IDAds` with the `ads.*`
  `userInfo["key"]` values for SDK failures, `Open4IDAdsBridge` with
  `bridge.not_configured` / `bridge.invalid_configuration` /
  `bridge.presenter_unavailable` for bridge-state failures.
- Events (`ads.initialized`, `ads.error`, `ads.rewardEarned`,
  `ads.dismissed`, `ads.consentChanged`) carry stable primitive payload
  keys only — no scripting ids, no publisher credentials. Completions and
  events run on the main queue.
- Consent and ATT queries mirror the raw facade (`consentStatus`,
  `canRequestAds`, `privacyOptionsRequired`, `showPrivacyOptionsForm`,
  `appTrackingStatus`, `requestTrackingAuthorization`, `openTrackingSettings`).

See `USER_GUIDE.md` ("Host bridge") for the full walkthrough.

## Testing

Google serves test ads automatically on simulators. For physical devices,
register the device hash the SDK prints in logs ("Use this device id to
register test devices") in the Portal's Ads tab (`test_devices`); the ads SDK
applies the list before initialization.

## Building and testing this package (monorepo source)

The Google Mobile Ads SDK has no macOS support, so use an iOS destination:

```bash
xcodebuild test -scheme Open4IDAds \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max'
```

The prebuilt release artifact is built by `Scripts/build-xcframework.sh`.
