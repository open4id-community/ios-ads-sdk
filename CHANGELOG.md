# Changelog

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
