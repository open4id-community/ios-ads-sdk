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
    .package(url: "https://github.com/open4id-community/ios-ads-sdk", from: "0.4.0"),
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
try await Open4IDAds.initialize(from: viewController)
```

### EU consent (UMP, built in)

`initialize(from:)` gathers GDPR/TCF v2.2 consent through Google's UMP SDK
(a Google-certified CMP) before the Google Mobile Ads SDK starts, as
required for serving ads in the EEA/UK (Google EU user consent policy):

1. `requestConsentInfoUpdate` on every app launch.
2. `ConsentForm.loadAndPresentIfRequired` — presents the privacy message
   when one is required; returns immediately elsewhere.
3. Start the Google Mobile Ads SDK only when `canRequestAds` is true — a
   previous session's decision counts, including when the update request
   itself fails.

```swift
do {
    try await Open4IDAds.initialize(from: viewController)
    // ads ready — serve now
} catch let error as AdsError where error.key.hasPrefix("ads.consent.") {
    // ads.consent.update_failed | ads.consent.form_failed |
    // ads.consent.not_granted — keep playing without ads.
} catch {
    // ads.disabled / ads.bootstrap.* / ads.network
}
```

Host-readable consent queries (no UMP types leak into your code):

| Call | Meaning |
|---|---|
| `Open4IDAds.consentStatus` | `unknown` \| `not_required` \| `required` \| `obtained` |
| `Open4IDAds.canRequestAds` | Ad requests are allowed under the gathered consent |
| `Open4IDAds.privacyOptionsRequired` | A visible privacy options entry point is required |

When `privacyOptionsRequired` is true, offer an always-available privacy
settings button that presents the form again:

```swift
if Open4IDAds.privacyOptionsRequired {
    privacyButton.isHidden = false
    // In the button handler:
    try await Open4IDAds.showPrivacyOptionsForm(from: viewController)
}
```

The plain `initialize()` keeps its old behavior (no consent gathering) for
hosts that run their own Google-certified CMP.

Publishing note: publish a privacy message for your AdMob app under
**Privacy & messaging** in the AdMob UI, otherwise the UMP SDK answers
`not_required` and no form appears (see Google's "Troubleshoot consent
status").

### App Tracking Transparency (ATT)

ATT is separate from UMP: UMP collects GDPR/TCF consent, ATT is Apple's
IDFA permission ("Ask App Not to Track"). Without ATT, Google serves
non-personalized ads; for personalized ads, hosts must:

1. Add `NSUserTrackingUsageDescription` to the app's `Info.plist`.
2. Request ATT **before** the first ad request — Apple crashes an ATT
   request without the usage description, and the prompt should not be
   stacked on top of the UMP form.

The SDK does not call ATT itself (it is app-scoped policy). A host-side
pattern that requests ATT only when the usage description is declared:

```objc
#import <AppTrackingTransparency/AppTrackingTransparency.h>

if ([NSBundle.mainBundle objectForInfoDictionaryKey:
        @"NSUserTrackingUsageDescription"] != nil
    && [ATTrackingManager trackingAuthorizationStatus]
        == ATTrackingManagerAuthorizationStatusNotDetermined) {
    [ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:
        ^(ATTrackingManagerAuthorizationStatus status) {
        [Open4IDAdsObjC initializeFromViewController:self completion:…];
    }];
} else {
    [Open4IDAdsObjC initializeFromViewController:self completion:…];
}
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

## 6. Objective-C hosts

Objective-C hosts import the generated header — SwiftPM hosts use
`#import <Open4IDAds-Swift.h>` — and the `ObjC` facade classes. (The package
omits a shared `module.modulemap`, so `@import Open4IDAds;` does not resolve
for SwiftPM consumers; direct XCFramework consumers can use `@import` via
the per-slice `Modules/module.modulemap`.) Every async entry point takes a
completion handler that runs on the main queue; `make`/`init` factories use
an `NSError` out parameter. Errors are `NSError` values in the `Open4IDAds`
domain — read the stable key from `userInfo[@"key"]`
(`ads.not_configured`, `ads.disabled`, `ads.not_initialized`,
`ads.format_not_configured`, `ads.bootstrap.<code>`, `ads.network`).

```objc
#import <Open4IDAds-Swift.h>

NSError *error = nil;

[Open4IDAdsObjC configureWithAppId:@"app_…"
                       environment:@"production"
                     publicSdkKey:@"sdk_pk_…"
                          bundleId:[[NSBundle mainBundle] bundleIdentifier]
                        completion:^(NSError *configureError) {
  if (configureError) {
    // ads.disabled / ads.bootstrap.<code> / ads.network: stay ad-free.
    return;
  }
  // Consent-gated: gathers GDPR/TCF consent through the UMP SDK first
  // (section 4, "EU consent"); the error carries an ads.consent.* key.
  [Open4IDAdsObjC initializeFromViewController:self
                                    completion:^(NSError *initError) {
    if (initError) { return; } // ads.not_configured / ads.disabled / ads.consent.*
    // Google Mobile Ads is ready; create controllers below.
  }];
}];

// Banner
Open4IDAdsBannerObjC *banner =
    [[Open4IDAdsBannerObjC alloc] initWithRootViewController:self error:&error];
if (banner) {
  banner.view.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:banner.view];
  [banner load];
}

// Interstitial
Open4IDAdsInterstitialObjC *interstitial =
    [Open4IDAdsInterstitialObjC makeWithError:&error];
if (interstitial) {
  [interstitial loadWithCompletion:^(NSError *loadError) {
    if (!loadError && interstitial.isLoaded) {
      [interstitial presentFromViewController:self completion:^{
        // Dismissed (or failed to present).
      }];
    }
  }];
}

// Rewarded
Open4IDAdsRewardedObjC *rewarded = [Open4IDAdsRewardedObjC makeWithError:&error];
if (rewarded) {
  rewarded.onReward = ^(NSString *format, NSInteger amount) {
    // Grant the reward (for example coins) to the player.
  };
  [rewarded loadWithCompletion:^(NSError *loadError) {
    if (!loadError && rewarded.isLoaded) {
      [rewarded presentFromViewController:self completion:^{
        // Dismissed (or failed to present).
      }];
    }
  }];
}
```

Already bootstrapped through your own code? Apply the parsed bootstrap
dictionary without another network call:

```objc
NSError *error = nil;
[Open4IDAdsObjC configureWithBootstrapDictionary:bootstrap error:&error];
// The bootstrap's `ads` block alone also works:
[Open4IDAdsObjC configureWithAdsDictionary:ads error:&error];
```

`Open4IDAdsObjC.isEnabled` reports whether the applied configuration serves
ads on iOS. `loadWithCompletion:` reports `ads.format_not_configured` when no
unit id is configured for that format, and `ads.network` for Google-side load
failures.

Consent queries mirror the Swift API: `Open4IDAdsObjC.consentStatus`
(`unknown` | `not_required` | `required` | `obtained`),
`Open4IDAdsObjC.canRequestAds`, `Open4IDAdsObjC.privacyOptionsRequired`, and
`[Open4IDAdsObjC showPrivacyOptionsFormFromViewController:nil completion:…]`
for the always-available privacy settings entry point.

## 7. Errors

| Error | Meaning | Typical handling |
|---|---|---|
| `AdsError.notConfigured` | `configure` never completed | Call configure before any controller. |
| `AdsError.disabled` | Portal block disabled (or platform off) | Treat as "no ads", keep playing. |
| `AdsError.notInitialized` | `initialize` never completed | Call initialize before serving. |
| `AdsError.formatNotConfigured(_:)` | No unit id for that format | Serve a different format or none. |
| `AdsError.bootstrap(_:)` | Bootstrap failed (code carried) | Retry next launch; never block gameplay. |
| `AdsError.network(_:)` | Transport or ad load failure | Retry next launch; never block gameplay. |
| `AdsError.consentUpdate(_:)` | UMP consent info update failed, no previous consent | Retry next launch; never block gameplay. |
| `AdsError.consentForm(_:)` | Consent / privacy options form failed | Retry next launch. |
| `AdsError.consentNotGranted` | Consent completed without permission to request ads | Treat as "no ads" (respect the user's choice). |

Objective-C hosts read the same stable key from `NSError.userInfo[@"key"]`
(`ads.not_configured`, `ads.disabled`, `ads.not_initialized`,
`ads.format_not_configured`, `ads.bootstrap.<code>`, `ads.network`,
`ads.consent.update_failed`, `ads.consent.form_failed`,
`ads.consent.not_granted`).

## 8. Verifying on a device

1. **Simulator**: Google always serves test ads — no configuration needed.
2. **Real device**: run once; the console prints the device hash. Add it to
   the Portal's `test_devices` for the iOS platform and save.
3. Confirm "Test Ad" labels on banner, interstitial, and rewarded formats.
4. Flip the Portal block off and confirm every entry point throws
   `AdsError.disabled` and no ad loads.

## 9. Optional host bridge (`Open4IDAdsBridge`)

Sections 4–6 use the raw facade directly. If you would rather hand the whole
ads lifecycle to the SDK — configuration, ATT/UMP ordering, presentation, and
the pending-action queue — select the additional `Open4IDAdsBridge` product
(additive; the `Open4IDAds` facade is unchanged) and wire your resolvers:

```swift
import Open4IDAdsBridge

let bridge = Open4IDAdsBridge(
    presenterResolver: { topMostViewController() },          // full-screen ads + UMP forms
    rootViewControllerResolver: { window.rootViewController }) // banner layout

bridge.onEvent = { event, payload in
    switch event {
    case Open4IDAdsBridgeEvents.initialized: break          // consent_status, can_request_ads
    case Open4IDAdsBridgeEvents.error: break                // key, message (+ format/detail/…)
    case Open4IDAdsBridgeEvents.rewardEarned: break         // format, amount
    case Open4IDAdsBridgeEvents.dismissed: break            // format (interstitial | rewarded)
    case Open4IDAdsBridgeEvents.consentChanged: break       // status, can_request_ads, privacy_options_required
    default: break
    }
}

// Configuration stays host-owned; standalone fields (endpoint optional):
bridge.configure(with: Open4IDAdsBridgeConfiguration(
    appId: "app_…", environment: "production",
    publicSdkKey: "sdk_pk_…", bundleId: Bundle.main.bundleIdentifier ?? "")) { error in }

// One call runs the full sequence, once, retryable after failure:
// ATT (only with a usage description, while notDetermined and active —
// deferred until active otherwise) → UMP consent → Google Mobile Ads.
bridge.initialize { error in }

// Serving (safe to call immediately — actions queue until initialized):
bridge.showBanner(at: .bottom)   // pinned to the root view's safe area
bridge.showBanner(at: .bottom, maxWidth: 320) // centered, capped at 320pt
bridge.hideBanner()              // or removeBanner()
bridge.showInterstitial()
bridge.showRewarded()
```

The optional `maxWidth` (Objective-C `showBannerAtPosition:maxWidth:`)
requests an anchored adaptive banner of that width in points, centered
horizontally in the root view. Omit it or pass `0` for the standard banner.
The previous banner is replaced and the width travels with queued requests.

```objc
#import <Open4IDAdsBridge/Open4IDAdsBridge-Swift.h>

Open4IDAdsBridge *bridge =
    [[Open4IDAdsBridge alloc] initWithPresenterResolver:^UIViewController * _Nullable { … }
                                   rootViewControllerResolver:^UIViewController * _Nullable { … }];
bridge.onEvent = ^(NSString *event, NSDictionary<NSString *, id> *payload) { … };

[bridge configureWithConfiguration:configuration completion:^(NSError *error) { … }];
[bridge initializeWithCompletion:^(NSError *error) { … }];

[bridge showBannerAtPosition:Open4IDAdsBridgeBannerPositionBottom];
// Optional narrower centered banner (points):
[bridge showBannerAtPosition:Open4IDAdsBridgeBannerPositionBottom maxWidth:320];
[bridge showInterstitial];
[bridge showRewarded];
```

Already bootstrapped through your own code? Skip the standalone fields and
hand over the parsed block (no second network call):

```objc
NSError *error = [bridge configureWithBootstrapDictionary:bootstrap];
// or its `ads` block alone: [bridge configureWithAdsDictionary:ads];
[bridge initializeWithCompletion:nil];
```

Contract notes:

- **Queue**: ad actions requested before initialization completes are queued
  and flushed in request order on success. A failed sequence clears the
  queue, emits `ads.error` with the failing step's key, and permits a retry
  on the next action or `initialize` call.
- **ATT**: the prompt is requested only when `NSUserTrackingUsageDescription`
  exists in Info.plist, the status is still `notDetermined`, and the app is
  active (a launch into the background defers the request until
  `UIApplicationDidBecomeActiveNotification`). `appTrackingStatus`,
  `requestTrackingAuthorization(completion:)`, and `openTrackingSettings()`
  are available for your own settings UI.
- **Consent**: `consentStatus`, `canRequestAds`, `privacyOptionsRequired`
  mirror the raw facade; `showPrivacyOptionsForm(completion:)` presents the
  UMP privacy options form with your resolved presenter and emits
  `ads.consentChanged` on success.
- **Errors**: SDK failures keep the `Open4IDAds` domain and `ads.*` keys
  (section 7); bridge-state failures use the `Open4IDAdsBridge` domain with
  `bridge.not_configured`, `bridge.invalid_configuration`, or
  `bridge.presenter_unavailable` in `userInfo[@"key"]`.
- **Threading**: completions and events run on the main queue. Call from any
  thread; the bridge hops.

## 10. Notes

- The SDK never gates gameplay on ads: every failure is a typed error the
  host catches.
- Revenue and impression reporting stays in the AdMob console; Open4ID does
  not collect ad metrics in this version.
