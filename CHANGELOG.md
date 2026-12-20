# Changelog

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
- Published as `Open4IDAds-0.1.0.xcframework.zip` at
  `https://github.com/open4id-community/ios-ads-sdk` (SwiftPM tag `v0.1.0`).

### Known gaps

- No Objective-C bridge yet (Cocos/ObjC hosts need a follow-up).
- Ad lifecycle events are not reported to the Core API (planned phase).
