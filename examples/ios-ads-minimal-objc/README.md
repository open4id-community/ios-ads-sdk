# Open4ID minimal iOS ads sample (Objective-C)

Pure Objective-C port of the ads surface of [`ios-ads-minimal`](../ios-ads-minimal):
consuming the **Open4ID Ads SDK** from a pure ObjC iOS app — no Swift, no
SwiftUI — through the optional `Open4IDAdsBridge` product (or, for raw-facade
reference, the `Open4IDAdsObjC` facades: `Open4IDAdsBannerObjC`,
`Open4IDAdsInterstitialObjC`, `Open4IDAdsRewardedObjC`).

The bridge owns the full ads lifecycle: standalone configuration (or a
host-supplied bootstrap dictionary), the one-time initialization sequence
(**App Tracking Transparency** first when
`NSUserTrackingUsageDescription` exists and the status is not determined →
**GDPR/TCF v2.2 consent** via UMP → **Google Mobile Ads** start), banner
layout with a host-injected root-view resolver, full-screen interstitial /
rewarded presentation with a presenter resolver, a pending-action queue for
calls made before initialization completes, and semantic events
(`ads.initialized`, `ads.error`, `ads.rewardEarned`, `ads.dismissed`,
`ads.consentChanged`). Consent failures surface with `ads.consent.*` keys;
without ATT Google serves non-personalized ads.

The bridge is **additive and ads-only**: the ads package stays independent of
the core auth SDK (decision D1), so an ObjC host that already has its own
auth (Cocos2d-x, custom backends) never needs the core SDK. The
auth/payments Objective-C sample lives in the core SDK repository
([`open4id-community/ios-sdk`](https://github.com/open4id-community/ios-sdk)
→ `examples/ios-sdk-minimal-objc`).

Same bundle id (`com.open4id.example.ios`) and dev fixtures as the sibling
samples — installing one replaces the other on the device.

## What the ads buttons do

1. **Ads: configure + initialize** — builds an
   `Open4IDAdsBridgeConfiguration` from the fields and calls
   `configureWithConfiguration:completion:`; the bridge runs bootstrap,
   gated ATT, UMP consent, and Google Mobile Ads startup as one sequence.
   Failures land in the console as stable error keys (`ads.disabled`,
   `ads.bootstrap.<code>`, `ads.network`, `bridge.invalid_configuration`, …)
   read from `userInfo[@"key"]` and the bridge's `ads.error` semantic event.
2. **Ads: apply Google test block** — host-injected configuration:
   `configureWithBootstrapDictionary:` applies an already-parsed bootstrap
   `ads` dictionary with **Google's official TEST ids**, no network call and
   no Portal configuration needed. On simulators (and registered test
   devices) this serves test ads for all three formats.
3. **Ads: banner** — shows the Portal-configured banner pinned to the bottom
   safe area (replaces any previous banner). Safe to tap before initialize:
   the bridge queues it and flushes it when initialization succeeds.
4. **Ads: centered banner (320pt)** — additive narrower banner demo:
   `showBannerAtPosition:maxWidth:320` requests an anchored adaptive banner
   capped at 320 points and centers it horizontally in the root view.
5. **Ads: hide banner** — removes the managed banner immediately.
6. **Ads: interstitial / rewarded** — load and present full screen; the
   rewarded `ads.rewardEarned` event logs the earned reward (type, amount)
   and `ads.dismissed` logs the dismissal format.

A format without a configured unit id emits an `ads.error` event with
`ads.format_not_configured` — that is the SDK's fail-fast contract, not a
sample bug.

## Files

| File | Purpose |
|------|---------|
| `main.m` | App entry point (`UIApplicationMain`) |
| `AppDelegate.h/.m` | App delegate; scene configuration (the iOS 27 SDK requires scene-lifecycle adoption) |
| `SceneDelegate.h/.m` | Creates the window and root view controller (same pattern as `ios-sdk-minimal-objc`) |
| `ViewController.h/.m` | Config fields, `Open4IDAdsBridge` lifecycle + semantic event sink, ads actions (including centered 320pt banner), log console, autotest hook |
| `Info.plist` | Bundle config + `GADApplicationIdentifier` (Google's TEST app id) + `NSUserTrackingUsageDescription` |
| `ios-ads-minimal-objc.xcodeproj/` | Xcode project referencing the published `ios-ads-sdk` SwiftPM package (`Open4IDAds` + `Open4IDAdsBridge` products) |

## Package wiring and the import form

The project references the published package through SwiftPM:
`https://github.com/open4id-community/ios-ads-sdk` (from `0.4.0`), which
serves the checksum-pinned `Open4IDAds` and `Open4IDAdsBridge` XCFrameworks
and resolves the `GoogleMobileAds` / UMP dependencies.

Objective-C files import the flattened generated headers directly:

```objc
#import <Open4IDAdsBridge-Swift.h>   // Open4IDAdsBridge (optional)
#import <Open4IDAds-Swift.h>         // raw facade / types
```

`@import Open4IDAdsBridge;` / `@import Open4IDAds;` do **not** resolve for
SwiftPM binary consumers — the XCFrameworks omit a shared `module.modulemap`
on purpose (it would collide with the core `Open4IDSDK` binary in hosts
linking both packages), and SwiftPM does not synthesize Clang modules for
binary targets. Everything else (`Open4IDAdsBridge`, `Open4IDAdsObjC`, the
facades, the `NSError` contract, semantic events) is identical to the Swift
API.

## Info.plist

The Google Mobile Ads SDK requires the AdMob application id at startup and
crashes without it, so the plist carries **Google's official test app id**
(`ca-app-pub-3940256099942544~3347511713`) — the sample can never serve real
ads. Replace it with your application's AdMob app id from the Portal's Ads
tab when you reuse this code. `NSUserTrackingUsageDescription` enables the
gated ATT prompt inside the bridge's initialization sequence.

## Prerequisites

For the Portal-driven flow: an Open4ID application with a development
environment, a public SDK key, and the iOS platform registered with this
bundle id; enable the **Ads** tab for iOS (AdMob app id + at least one unit
id) — Google's test ids are fine:
`ca-app-pub-3940256099942544/6300978111` (banner), `/1033173712`
(interstitial), `/5224354917` (rewarded).

For an instant simulator demo without any Portal configuration, tap
**Ads: apply Google test block**, then any format button.

## Build and run

```bash
cd examples/ios-ads-minimal-objc
open ios-ads-minimal-objc.xcodeproj   # then pick an iPhone simulator and Run
```

Command line:

```bash
xcodebuild -project ios-ads-minimal-objc.xcodeproj -scheme ios-ads-minimal-objc \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max' build
```

## Local-stack and automated checks

The default Endpoint stays the production `https://id.open4id.com/api`. For
local-stack runs, launch-time environment overrides pre-fill the
configuration fields (same hook as the Swift sibling sample):

```sh
SIMCTL_CHILD_OPEN4ID_ENDPOINT=https://local.open4id.com/api
SIMCTL_CHILD_OPEN4ID_AUTOTEST=ads-banner   # or ads-interstitial, ads-rewarded
```

The ads autotest modes configure + initialize with the field values through
the bridge, then exercise one format and append the typed outcomes to the
shared console. Every console line (including the semantic event summaries)
is also mirrored to stdout and to `Documents/open4id-log.txt` inside the app
container, so a device session can be inspected afterwards with
`xcrun devicectl device copy from --domain-type appDataContainer`.
