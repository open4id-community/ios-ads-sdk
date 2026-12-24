# Open4ID minimal iOS ads sample (Objective-C)

Pure Objective-C port of the ads surface of [`ios-ads-minimal`](../ios-ads-minimal):
consuming the **Open4ID Ads SDK** from a pure ObjC iOS app — no Swift, no
SwiftUI — through the `Open4IDAdsObjC` facades (`Open4IDAdsBannerObjC`,
`Open4IDAdsInterstitialObjC`, `Open4IDAdsRewardedObjC`).

Ads initialization requests **App Tracking Transparency** first (Apple's
"Ask App Not to Track" prompt — the sample declares
`NSUserTrackingUsageDescription`), then gathers **GDPR/TCF v2.2 consent**
through the SDK's built-in UMP flow
(`[Open4IDAdsObjC initializeFromViewController:completion:]`) before the
Google Mobile Ads SDK starts. Consent failures surface as `ads.consent.*`
keys; without ATT Google serves non-personalized ads.

The sample links **only** the ads package: the ads SDK is standalone by
design (decision D1), so an ObjC host that already has its own auth (Cocos2d-x,
custom backends) never needs the core SDK. The auth/payments Objective-C
sample lives in the core SDK repository
([`open4id-community/ios-sdk`](https://github.com/open4id-community/ios-sdk)
→ `examples/ios-sdk-minimal-objc`).

Same bundle id (`com.open4id.example.ios`) and dev fixtures as the sibling
samples — installing one replaces the other on the device.

## What the ads buttons do

1. **Ads: configure + initialize** — the SDK performs its own bootstrap call
   (`POST /api/client/bootstrap`, same public SDK key, cached server-side),
   applies the `ads` block from the Portal's Ads tab, applies the configured
   test devices, and starts the Google Mobile Ads SDK. Failures land in the
   console as stable `NSError` keys (`ads.disabled`, `ads.bootstrap.<code>`,
   `ads.network`, …) read from `userInfo[@"key"]`.
2. **Ads: apply Google test block** — host-injected configuration: applies an
   already-parsed bootstrap `ads` dictionary through
   `configureWithBootstrapDictionary:error:` with **Google's official TEST
   ids**, no network call and no Portal configuration needed. On simulators
   (and registered test devices) this serves test ads for all three formats.
3. **Ads: banner** — pins a banner view to the bottom of the screen and
   loads from the configured `banner_unit_id` (replaces any previous banner).
4. **Ads: interstitial / rewarded** — load and present full screen; the
   rewarded `onReward` block logs the earned reward (type, amount).

A format without a configured unit id answers `ads.format_not_configured` —
that is the SDK's fail-fast contract, not a sample bug.

## Files

| File | Purpose |
|------|---------|
| `main.m` | App entry point (`UIApplicationMain`) |
| `AppDelegate.h/.m` | App delegate; scene configuration (the iOS 27 SDK requires scene-lifecycle adoption) |
| `SceneDelegate.h/.m` | Creates the window and root view controller (same pattern as `ios-sdk-minimal-objc`) |
| `ViewController.h/.m` | Config fields, the five ads actions, log console, autotest hook |
| `Info.plist` | Bundle config + `GADApplicationIdentifier` (Google's TEST app id) |
| `ios-ads-minimal-objc.xcodeproj/` | Xcode project referencing the published `ios-ads-sdk` SwiftPM package |

## Package wiring and the import form

The project references the published package through SwiftPM:
`https://github.com/open4id-community/ios-ads-sdk` (from `0.4.0`), which
serves the checksum-pinned `Open4IDAds` XCFramework and resolves the
`GoogleMobileAds` dependency.

Objective-C files import the flattened generated header directly:

```objc
#import <Open4IDAds-Swift.h>
```

`@import Open4IDAds;` does **not** resolve for SwiftPM binary consumers —
the XCFramework omits a shared `module.modulemap` on purpose (it would
collide with the core `Open4IDSDK` binary in hosts linking both packages),
and SwiftPM does not synthesize a Clang module for binary targets.
Everything else (`Open4IDAdsObjC`, the facades, the `NSError` contract) is
identical to the Swift API.

## Info.plist

The Google Mobile Ads SDK requires the AdMob application id at startup and
crashes without it, so the plist carries **Google's official test app id**
(`ca-app-pub-3940256099942544~3347511713`) — the sample can never serve real
ads. Replace it with your application's AdMob app id from the Portal's Ads
tab when you reuse this code.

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

The ads autotest modes configure + initialize with the field values, then
exercise one format and append the typed outcomes to the shared console.
Every console line is also mirrored to stdout and to
`Documents/open4id-log.txt` inside the app container, so a device session
can be inspected afterwards with
`xcrun devicectl device copy from --domain-type appDataContainer`.
