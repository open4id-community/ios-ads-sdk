# Changelog

## 0.4.0 (2026-12-24)

New optional product `Open4IDAdsBridge` (additive; the existing `Open4IDAds`
product and target are unchanged):

- Objective-C-first host bridge over the ads SDK: configuration
  (standalone fields via `Open4IDAdsBridgeConfiguration`, or an
  already-parsed bootstrap/ads dictionary through `configureWithBootstrapDictionary:`
  / `configureWithAdsDictionary:`), one-time ATT → UMP → Google Mobile Ads
  initialization through `Open4IDAdsObjC`, banner / interstitial / rewarded
  presentation with host-injected presenter and root-view resolvers
  (including an optional centered maximum banner width in points), and a
  pending-action queue flushed in order on success (cleared on failure, with
  retry permitted).
- ATT gating mirrors the reference host bridge: the prompt is requested only
  when `NSUserTrackingUsageDescription` exists, the status is still
  `notDetermined`, and the app is active — deferred until
  `UIApplicationDidBecomeActiveNotification` when launched inactive. ATT
  status/request/open-settings operations are exposed alongside the UMP
  consent queries (`consentStatus`, `canRequestAds`,
  `privacyOptionsRequired`, `showPrivacyOptionsForm`).
- Semantic events through one callback (`onEvent`): `ads.initialized`,
  `ads.error`, `ads.rewardEarned` (`format`, `amount`), `ads.dismissed`
  (`format`), `ads.consentChanged` (`status`, `can_request_ads`,
  `privacy_options_required`) — stable primitive payloads only, no Lua
  event ids, no publisher credentials. Completions and events run on the
  main queue.
- Bridge-only errors use the `Open4IDAdsBridge` NSError domain with stable
  keys (`bridge.not_configured`, `bridge.invalid_configuration`,
  `bridge.presenter_unavailable`); ads-SDK failures keep the `Open4IDAds`
  domain and keys.
- Optional adaptive banner width: `Open4IDAdsBannerObjC`
  `initWithRootViewController:maxWidth:error:` (and `BannerController`
  `maxWidth:`) requests a centered anchored adaptive banner capped at that
  width in points; the existing standard banner remains the default. The
  bridge exposes `showBanner(at:maxWidth:)` / `showBannerAtPosition:maxWidth:`,
  clamping the cap to the root view's width and pinning the banner centered.
- Isolated seams over the system services (ATT status/request/settings,
  application state, ads backend, controllers) so unit tests verify
  ordering, deferral, failure, and queue behavior without system prompts or
  real ads. Test targets `Open4IDAdsBridgeTests` (50 tests) and
  `Open4IDAdsBridgeObjCTests` (pure Objective-C compile tests, 2 tests);
  a shared `Open4IDAds` scheme keeps `xcodebuild test -scheme Open4IDAds`
  covering every test bundle.
- **Example**: `examples/ios-ads-minimal-objc` now consumes
  `Open4IDAdsBridge` (configuration/initialize plus parsed Google-test block,
  default banner, centered 320pt banner, hide banner, interstitial, rewarded,
  semantic events); its published SwiftPM variant imports the generated
  headers directly. The Swift `ios-ads-minimal` stays a direct raw-SDK
  reference.

## 0.3.0 (2026-12-23)

Google UMP consent flow (GDPR / EU user consent policy compliance):

- `Open4IDAds.initialize(from:)` gathers consent through Google's UMP SDK
  (certified CMP, TCF v2.2) before starting the Google Mobile Ads SDK:
  `requestConsentInfoUpdate` on every launch, `ConsentForm.loadAndPresentIfRequired`,
  GMA startup gated on `canRequestAds`. A previous session's consent counts,
  including when the update request itself fails (Google's flow). Consent
  failures throw typed `AdsError` with `ads.consent.update_failed` /
  `ads.consent.form_failed` / `ads.consent.not_granted`.
- Consent queries without UMP type leakage: `Open4IDAds.consentStatus`
  (`unknown | not_required | required | obtained`), `canRequestAds`,
  `privacyOptionsRequired`, and `showPrivacyOptionsForm(from:)` for the
  always-available privacy settings entry point.
- Objective-C bridge: `initializeFromViewController:completion:`,
  `consentStatus`, `canRequestAds`, `privacyOptionsRequired`, and
  `showPrivacyOptionsFormFromViewController:completion:`.
- The plain `initialize()` keeps its old behavior (no consent gathering) for
  hosts with their own certified CMP.
- New dependency `GoogleUserMessagingPlatform` (SPM, from 3.0.0; already a
  transitive dependency of GoogleMobileAds 12.x).
- New `ConsentStatusTests`; unit tests now 28.
- Published as `Open4IDAds-0.3.0.xcframework.zip` (SHA-256
  `c50505aa4730fb425590a4a56d189d5ed8021a458d938373db3d84a23845116e`) at
  `https://github.com/open4id-community/ios-ads-sdk` (SwiftPM tag `v0.3.0`).
  Built with Xcode 26.6 (Swift 6.3.3): `Scripts/build-xcframework.sh` now
  passes `-alias-module-names-in-module-interface` so the textual interface
  uses the aliased module form — the public `enum Open4IDAds` shadows the
  module name, which otherwise fails interface verification on Swift < 6.4
  (6.4+ emits the alias form by default).

## 0.2.0 (2026-12-20)

- Objective-C bridge for native hosts (SwiftPM hosts import
  `#import <Open4IDAds-Swift.h>`):
  - `Open4IDAdsObjC` — completion-handler `configureWithAppId:…completion:`
    (production endpoint or explicit `endpoint:`), dictionary
    `configureWithBootstrapDictionary:error:` /
    `configureWithAdsDictionary:error:`, `initializeWithCompletion:`, and
    `isEnabled`.
  - `Open4IDAdsBannerObjC`, `Open4IDAdsInterstitialObjC`, and
    `Open4IDAdsRewardedObjC` — fail-fast factories/initializers, load/present
    completion handlers, and the rewarded `onReward` block.
  - All completion handlers run on the main queue.
- `AdsError` now bridges to `NSError` in the `Open4IDAds` domain with stable
  string keys in `userInfo[@"key"]` (`ads.not_configured`, `ads.disabled`,
  `ads.not_initialized`, `ads.format_not_configured`,
  `ads.bootstrap.<code>`, `ads.network`), matching the Android SDK codes.
- Unit tests expanded to 26 (bridge, NSError mapping, dictionary configure,
  fail-fast controller factories).
- Published as `Open4IDAds-0.2.0.xcframework.zip` (SHA-256
  `8143d8c12cd708698a674a6a3a3f1853ea57ae82e835171beb58bcb3241e8ee9`) at
  `https://github.com/open4id-community/ios-ads-sdk` (SwiftPM tag `v0.2.0`).

## 0.1.0 (2026-12-20)

Initial release.

- `Open4IDAds.configure(...)` (standalone bootstrap) and
  `configure(with:)` (host-injected `ads` block); both throw
  `AdsError.disabled` uniformly when the Portal block is disabled.
- `Open4IDAds.initialize()` wraps Google Mobile Ads startup; test devices
  from the configuration are applied before the first request.
- `BannerController`, `InterstitialController`, `RewardedController` with
  fail-fast typed errors (`notConfigured`, `disabled`, `notInitialized`,
  `formatNotConfigured`).
- Configuration layer fully unit-tested (17 tests); ad serving itself is
  verified through the manual device checklist in USER_GUIDE.md.
- Published as `Open4IDAds-0.1.0.xcframework.zip` (SHA-256
  `3a8d055ab9027039db81554d08602dcf86df09b1b77560f22514ffc53b09f5fd`) at
  `https://github.com/open4id-community/ios-ads-sdk` (SwiftPM tag `v0.1.0`).
  The XCFramework omits `Headers/module.modulemap` so apps linking this
  binary package alongside the core `Open4IDSDK` binary package build
  without a header-map collision.

### Known gaps

- Ad lifecycle events are not reported to the Core API (planned phase).
