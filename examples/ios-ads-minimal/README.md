# Open4ID minimal iOS ads sample

The ads variant of the core [`ios-sdk-minimal`](https://github.com/open4id-community/ios-sdk/tree/main/examples/ios-sdk-minimal)
sample: the same auth flows (bootstrap, social, session, email/password) plus
the **Open4ID ads SDK** — standalone configure (reading the public `ads`
block), consent-gated Google Mobile Ads initialization, banner,
interstitial, and rewarded, each logging its typed outcomes into the shared
console.

Ads initialization requests **App Tracking Transparency** first (Apple's
"Ask App Not to Track" prompt — the sample declares
`NSUserTrackingUsageDescription`), then gathers **GDPR/TCF v2.2 consent**
through the SDK's built-in UMP flow (`Open4IDAds.initialize(from:)`) before
the Google Mobile Ads SDK starts. Consent failures surface as
`ads.consent.*` keys; without ATT Google serves non-personalized ads.

Same bundle id (`com.open4id.example.ios`) and redirect URI as
`ios-sdk-minimal` — installing one replaces the other on the device.

## What the ads buttons do

1. **Ads: configure + initialize** — the ads SDK performs its own bootstrap
   call, applies the `ads` configuration from the Portal's Ads tab, applies
   the configured test devices, and starts the Google Mobile Ads SDK. Typed
   failures (`AdsError.disabled`, `.notConfigured`, …) land in the console.
2. **Ads: banner** — places a `BannerController` view at the bottom of the
   screen and loads from the Portal-configured `banner_unit_id`.
3. **Ads: interstitial / rewarded** — load and present full screen; the
   rewarded callback logs the earned reward (type, amount).

A format without a Portal unit id answers
`AdsError.formatNotConfigured(_:)` — that is the SDK's fail-fast contract,
not a sample bug.

## Package wiring

The project resolves two SwiftPM packages:

- [open4id-community/ios-sdk](https://github.com/open4id-community/ios-sdk)
  (from `1.2.0`) — the core `Open4IDSDK` (auth + payments, dependency-free)
- [open4id-community/ios-ads-sdk](https://github.com/open4id-community/ios-ads-sdk)
  (from `0.4.0`) — the ads `Open4IDAds` package, which carries the
  `GoogleMobileAds` dependency

## Info.plist

The Google Mobile Ads SDK requires the AdMob application id at startup and
crashes without it, so the plist carries **Google's official test app id**
(`ca-app-pub-3940256099942544~3347511713`) — the sample can never serve real
ads. Replace it with your application's AdMob app id from the Portal's Ads
tab when you reuse this code.

## Prerequisites

An Open4ID application with a public SDK key and the iOS platform registered
with this bundle id. For ads, open the **Ads** tab for your target
environment and enable AdMob — iOS (AdMob app id + at least one unit id).
Google's test ids work:

- banner: `ca-app-pub-3940256099942544/6300978111`
- interstitial: `ca-app-pub-3940256099942544/1033173712`
- rewarded: `ca-app-pub-3940256099942544/5224354917`

## Build and run

```bash
cd examples/ios-ads-minimal
open ios-ads-minimal.xcodeproj   # then pick an iPhone simulator and Run
```

Command line (for example with the iPhone 17 Pro simulator):

```bash
xcodebuild -project ios-ads-minimal.xcodeproj -scheme ios-ads-minimal \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## Endpoint and automation overrides

The default Endpoint stays the production `https://id.open4id.com/api`. For
another Open4ID deployment, launch-time environment overrides pre-fill the
configuration fields (no UI editing needed):

```sh
SIMCTL_CHILD_OPEN4ID_ENDPOINT=https://your-node.example.com/api
SIMCTL_CHILD_OPEN4ID_PORTAL_ORIGIN=https://your-portal.example.com
SIMCTL_CHILD_OPEN4ID_AUTOTEST=ads-banner   # or ads-interstitial, ads-rewarded
```

On a connected iPhone, pass the same names through
`xcrun devicectl device process launch -e '{"OPEN4ID_ENDPOINT":"…","OPEN4ID_AUTOTEST":"ads-banner"}'`.
The ads autotest modes configure + initialize, then exercise one format and
append the typed outcomes to the shared console.

See [USER_GUIDE.md](../../USER_GUIDE.md) for the full integration reference.
