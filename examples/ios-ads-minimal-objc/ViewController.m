#import "ViewController.h"

// Pure-Objective-C consumer of the Open4ID Ads SDK. This sample resolves
// the published binary package through SwiftPM, so the generated header is
// imported directly: the XCFramework omits a shared module.modulemap on
// purpose (it would collide with the core Open4IDSDK binary in hosts
// linking both packages), and SwiftPM does not synthesize an Open4IDAds
// Clang module for binary targets. Everything else matches the SDK docs —
// Open4IDAdsObjC facades, NSError domain Open4IDAds, userInfo[@"key"].
#import <Open4IDAds-Swift.h>
#import <AppTrackingTransparency/AppTrackingTransparency.h>

NS_ASSUME_NONNULL_BEGIN

/// Google's official TEST AdMob ids: the sample can never serve real ads.
/// Replace with your application's ids from the Portal's Ads tab.
static NSString *const kGoogleTestAppId = @"ca-app-pub-3940256099942544~3347511713";
static NSString *const kGoogleTestBannerId = @"ca-app-pub-3940256099942544/6300978111";
static NSString *const kGoogleTestInterstitialId = @"ca-app-pub-3940256099942544/1033173712";
static NSString *const kGoogleTestRewardedId = @"ca-app-pub-3940256099942544/5224354917";

/// Stable error key for the log console: userInfo[@"key"] (ads.disabled,
/// ads.not_configured, ads.format_not_configured, ads.bootstrap.<code>,
/// ads.network, …), falling back to the localized description.
static NSString *AdsKey(NSError *error) {
    id key = [error.userInfo objectForKey:@"key"];
    if ([key isKindOfClass:[NSString class]] && [(NSString *)key length] > 0) {
        return key;
    }
    NSString *text = error.localizedDescription;
    return text.length > 0 ? text : @"unknown error";
}

@interface ViewController ()

/// Configuration fields (dev fixtures; the sample bundle id
/// com.open4id.example.ios is registered on the development application).
@property (strong, nonatomic) UITextField *appIdField;
@property (strong, nonatomic) UITextField *environmentField;
@property (strong, nonatomic) UITextField *publicSdkKeyField;
@property (strong, nonatomic) UITextField *endpointField;
@property (strong, nonatomic) UITextField *bundleIdField;

/// Log console.
@property (strong, nonatomic) UITextView *logView;
@property (strong, nonatomic) NSMutableArray<NSString *> *logLines;

/// The pinned banner (replaced on every "Ads: banner" tap instead of
/// stacking).
@property (strong, nonatomic, nullable) Open4IDAdsBannerObjC *banner;

/// One-shot guard for the launch-time autotest (full-screen ads cover and
/// re-expose the view).
@property (nonatomic, assign) BOOL didRunAutotest;

@end

@implementation ViewController

// MARK: - View lifecycle

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.title = @"Open4ID Ads (Objective-C)";

    [self buildForm];

    self.logLines = [NSMutableArray array];
    [self log:@"[ios-ads-minimal-objc] Ready."];

    [self runAutotestIfNeeded];
}

/// UIScrollView + stack form: configuration fields, the ads buttons, and
/// the log console.
- (void)buildForm {
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 10;
    stack.alignment = UIStackViewAlignmentFill;
    stack.layoutMargins = UIEdgeInsetsMake(16, 16, 16, 16);
    stack.layoutMarginsRelativeArrangement = YES;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],
    ]];

    [stack addArrangedSubview:[self sectionLabel:@"Configuration"]];
    self.appIdField = [self addFieldToStack:stack
                                      title:@"App ID"
                                      value:@"app_4a17c6406abaefdf0d9a705e7175b37c"];
    self.environmentField = [self addFieldToStack:stack
                                            title:@"Environment"
                                            value:@"development"];
    self.publicSdkKeyField = [self addFieldToStack:stack
                                             title:@"Public SDK key"
                                             value:@"sdk_pk_1c91d1ee8bcf04e9226c09f291bd18c21ceeaa6f61b34203"];
    // Same launch-time override as the Swift sibling sample.
    NSString *endpoint = NSProcessInfo.processInfo.environment[@"OPEN4ID_ENDPOINT"];
    self.endpointField = [self addFieldToStack:stack
                                         title:@"Endpoint"
                                         value:endpoint.length > 0 ? endpoint
                                                                   : @"https://id.open4id.com/api"];
    self.bundleIdField = [self addFieldToStack:stack
                                         title:@"Bundle ID"
                                         value:@"com.open4id.example.ios"];

    [stack addArrangedSubview:[self sectionLabel:@"Ads (Open4IDAds)"]];
    [stack addArrangedSubview:[self button:@"Ads: configure + initialize"
                                    action:@selector(configureAndInitialize)]];
    [stack addArrangedSubview:[self button:@"Ads: apply Google test block"
                                    action:@selector(applyGoogleTestBlock)]];
    [stack addArrangedSubview:[self button:@"Ads: banner" action:@selector(showBanner)]];
    [stack addArrangedSubview:[self button:@"Ads: interstitial" action:@selector(showInterstitial)]];
    [stack addArrangedSubview:[self button:@"Ads: rewarded" action:@selector(showRewarded)]];

    [stack addArrangedSubview:[self sectionLabel:@"Log"]];
    self.logView = [[UITextView alloc] init];
    self.logView.editable = NO;
    self.logView.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    self.logView.layer.borderColor = [UIColor separatorColor].CGColor;
    self.logView.layer.borderWidth = 1;
    self.logView.layer.cornerRadius = 8;
    [self.logView setContentHuggingPriority:250 forAxis:UILayoutConstraintAxisVertical];
    NSLayoutConstraint *logHeight =
        [self.logView.heightAnchor constraintGreaterThanOrEqualToConstant:220];
    logHeight.priority = 900;
    [logHeight setActive:YES];
    [stack addArrangedSubview:self.logView];
}

#pragma mark Form helpers

- (UILabel *)sectionLabel:(NSString *)text {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    return label;
}

/// Title + text-field pair added to `stack`; returns the text field.
- (UITextField *)addFieldToStack:(UIStackView *)stack
                           title:(NSString *)title
                           value:(NSString *)value {
    UIStackView *row = [[UIStackView alloc] init];
    row.axis = UILayoutConstraintAxisVertical;
    row.spacing = 2;

    UILabel *label = [[UILabel alloc] init];
    label.text = title;
    label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    label.textColor = [UIColor secondaryLabelColor];

    UITextField *field = [[UITextField alloc] init];
    field.text = value;
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.adjustsFontSizeToFitWidth = YES;
    field.minimumFontSize = 9;

    [row addArrangedSubview:label];
    [row addArrangedSubview:field];
    [stack addArrangedSubview:row];
    return field;
}

- (UIButton *)button:(NSString *)title action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    UIButtonConfiguration *configuration = [UIButtonConfiguration plainButtonConfiguration];
    configuration.title = title;
    configuration.contentInsets = NSDirectionalEdgeInsetsMake(10, 12, 10, 12);
    button.configuration = configuration;
    button.layer.borderColor = [UIColor systemBlueColor].CGColor;
    button.layer.borderWidth = 1;
    button.layer.cornerRadius = 8;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

#pragma mark Log console

- (void)log:(NSString *)line {
    [self.logLines addObject:line];
    self.logView.text = [self.logLines componentsJoinedByString:@"\n"];
    [self.logView scrollRangeToVisible:NSMakeRange(self.logView.text.length, 0)];
    // Console + file mirror so an automated device session can be inspected
    // afterwards without the screen (same pattern as the core samples):
    // `devicectl device copy from --domain-type appDataContainer` pulls
    // Documents/open4id-log.txt off the device.
    printf("[ios-ads-minimal-objc] %s\n", line.UTF8String);
    [self persistLog];
}

/// Mirrors the log console into Documents/open4id-log.txt.
- (void)persistLog {
    NSURL *documents = [[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory
                                                                inDomains:NSUserDomainMask] firstObject];
    if (!documents) {
        return;
    }
    NSURL *url = [documents URLByAppendingPathComponent:@"open4id-log.txt"];
    NSString *text = [self.logLines componentsJoinedByString:@"\n"];
    [text writeToURL:url atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

#pragma mark Ads actions

/// Standalone configuration: the SDK performs its own bootstrap call for
/// the public ads block, then Google Mobile Ads is initialized with the
/// configured app ID and test devices.
- (void)configureAndInitialize {
    [self configureAndInitializeWithCompletion:nil];
}

/// Same flow with an optional completion (runs on the main queue after
/// initialize finished, `succeeded` = both steps applied); the launch-time
/// autotest chains the format exercise off it instead of a fixed delay.
- (void)configureAndInitializeWithCompletion:(void (^ _Nullable)(BOOL succeeded))completion {
    __weak typeof(self) weakSelf = self;
    [Open4IDAdsObjC configureWithAppId:self.appIdField.text
                           environment:self.environmentField.text
                         publicSdkKey:self.publicSdkKeyField.text
                              bundleId:self.bundleIdField.text
                              endpoint:self.endpointField.text
                            completion:^(NSError *error) {
        if (error) {
            [weakSelf log:[NSString stringWithFormat:@"ads configure failed: %@", AdsKey(error)]];
            if (completion) { completion(NO); }
            return;
        }
        // App Tracking Transparency first (Ask App Not to Track): requested
        // only while the status is not determined and the app declares a
        // usage description; Apple shows the prompt at most once per
        // install. Then the consent-gated initialize: the SDK gathers
        // GDPR/TCF consent through the UMP SDK before the Google Mobile Ads
        // SDK starts; consent failures carry ads.consent.* keys.
        if ([NSBundle.mainBundle objectForInfoDictionaryKey:
                @"NSUserTrackingUsageDescription"] != nil
            && [ATTrackingManager trackingAuthorizationStatus]
                == ATTrackingManagerAuthorizationStatusNotDetermined) {
            [ATTrackingManager
                requestTrackingAuthorizationWithCompletionHandler:^(
                    ATTrackingManagerAuthorizationStatus status) {
                [weakSelf initializeAdsThen:completion];
            }];
            return;
        }
        [weakSelf initializeAdsThen:completion];
    }];
}

/// Consent-gated initialize (UMP first, then Google Mobile Ads); the view
/// controller presents the UMP form when one is required.
- (void)initializeAdsThen:(void (^ _Nullable)(BOOL succeeded))completion {
    __weak typeof(self) weakSelf = self;
    [Open4IDAdsObjC initializeFromViewController:self
                                      completion:^(NSError *initError) {
        if (initError) {
            [weakSelf log:[NSString stringWithFormat:@"ads initialize failed: %@",
                                              AdsKey(initError)]];
            if (completion) { completion(NO); }
            return;
        }
        [weakSelf log:[NSString stringWithFormat:@"ads: initialized (isEnabled=%@, att=%@)",
                     Open4IDAdsObjC.isEnabled ? @"YES" : @"NO",
                     [self appTrackingStatusName]]];
        if (completion) { completion(YES); }
    }];
}

/// The ATT decision for the log console.
- (NSString *)appTrackingStatusName {
    switch ([ATTrackingManager trackingAuthorizationStatus]) {
        case ATTrackingManagerAuthorizationStatusNotDetermined: return @"not_determined";
        case ATTrackingManagerAuthorizationStatusRestricted: return @"restricted";
        case ATTrackingManagerAuthorizationStatusDenied: return @"denied";
        case ATTrackingManagerAuthorizationStatusAuthorized: return @"authorized";
    }
    return @"unknown";
}

/// Host-injected configuration: apply an already-parsed bootstrap `ads`
/// block without another network call. This sample injects Google's
/// official TEST ids, so the run serves test ads on every simulator and
/// registered test device. Real hosts parse their own bootstrap response
/// (or hand-build the ads block) and call the same entry point.
- (void)applyGoogleTestBlock {
    NSDictionary<NSString *, id> *iosPlatform = @{
        @"enabled": @YES,
        @"app_id": kGoogleTestAppId,
        @"banner_unit_id": kGoogleTestBannerId,
        @"interstitial_unit_id": kGoogleTestInterstitialId,
        @"rewarded_unit_id": kGoogleTestRewardedId,
    };
    NSDictionary<NSString *, id> *bootstrap = @{
        @"ads": @{@"enabled": @YES, @"admob": @{@"ios": iosPlatform}},
    };
    NSError *error = nil;
    [Open4IDAdsObjC configureWithBootstrapDictionary:bootstrap error:&error];
    if (error) {
        [self log:[NSString stringWithFormat:@"ads configure failed: %@", AdsKey(error)]];
        return;
    }
    [self log:[NSString stringWithFormat:@"ads: applied Google test block (isEnabled=%@)",
               Open4IDAdsObjC.isEnabled ? @"YES" : @"NO"]];
}

- (void)showBanner {
    NSError *error = nil;
    Open4IDAdsBannerObjC *banner =
        [[Open4IDAdsBannerObjC alloc] initWithRootViewController:self error:&error];
    if (!banner) {
        [self log:[NSString stringWithFormat:@"ads banner failed: %@", AdsKey(error)]];
        return;
    }
    // Replace any previous banner instead of stacking them.
    [self.banner.view removeFromSuperview];
    UIView *view = banner.view;
    view.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:view];
    [NSLayoutConstraint activateConstraints:@[
        [view.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [view.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
    ]];
    [banner load];
    self.banner = banner;
    [self log:@"ads: banner requested (Test Ad expected on simulators/registered devices)"];
}

- (void)showInterstitial {
    NSError *error = nil;
    Open4IDAdsInterstitialObjC *interstitial = [Open4IDAdsInterstitialObjC makeWithError:&error];
    if (!interstitial) {
        [self log:[NSString stringWithFormat:@"ads interstitial failed: %@", AdsKey(error)]];
        return;
    }
    [interstitial loadWithCompletion:^(NSError *loadError) {
        if (loadError) {
            [self log:[NSString stringWithFormat:@"ads interstitial load failed: %@",
                                             AdsKey(loadError)]];
            return;
        }
        if (!interstitial.isLoaded) {
            [self log:@"ads: interstitial not ready"];
            return;
        }
        [interstitial presentFromViewController:self completion:^{
            [self log:@"ads: interstitial dismissed"];
        }];
    }];
}

- (void)showRewarded {
    NSError *error = nil;
    Open4IDAdsRewardedObjC *rewarded = [Open4IDAdsRewardedObjC makeWithError:&error];
    if (!rewarded) {
        [self log:[NSString stringWithFormat:@"ads rewarded failed: %@", AdsKey(error)]];
        return;
    }
    // onReward fires when the player earns the reward (format, amount);
    // grant the reward in your game here.
    rewarded.onReward = ^(NSString *format, NSInteger amount) {
        [self log:[NSString stringWithFormat:@"ads: REWARD earned type=%@ amount=%ld",
                   format, (long)amount]];
    };
    [rewarded loadWithCompletion:^(NSError *loadError) {
        if (loadError) {
            [self log:[NSString stringWithFormat:@"ads rewarded load failed: %@",
                                             AdsKey(loadError)]];
            return;
        }
        if (!rewarded.isLoaded) {
            [self log:@"ads: rewarded not ready"];
            return;
        }
        [rewarded presentFromViewController:self completion:^{
            [self log:@"ads: rewarded dismissed"];
        }];
    }];
}

#pragma mark Autotest

/// Launch-time verification hook shared with the Swift sibling sample:
/// SIMCTL_CHILD_OPEN4ID_AUTOTEST=ads-banner|ads-interstitial|ads-rewarded
/// configures + initializes, then exercises one format and appends the
/// typed outcomes to the console.
- (void)runAutotestIfNeeded {
    if (self.didRunAutotest) {
        return;
    }
    NSString *autotest = NSProcessInfo.processInfo.environment[@"OPEN4ID_AUTOTEST"];
    if (![autotest hasPrefix:@"ads-"]) {
        return;
    }
    self.didRunAutotest = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [weakSelf log:@"autotest: ads configure + initialize"];
        // Chain the format exercise off the async configure completion
        // (not a fixed delay), so the banner/interstitial/rewarded call can
        // never race the bootstrap + Google Mobile Ads startup.
        [weakSelf configureAndInitializeWithCompletion:^(BOOL succeeded) {
            if (!succeeded) {
                [weakSelf log:@"autotest: configure/initialize failed; stopping"];
                return;
            }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                if ([autotest isEqualToString:@"ads-banner"]) {
                    [weakSelf showBanner];
                    [weakSelf log:@"autotest: banner request returned; keeping it pinned"];
                } else if ([autotest isEqualToString:@"ads-interstitial"]) {
                    [weakSelf log:@"autotest: interstitial load + present"];
                    [weakSelf showInterstitial];
                } else if ([autotest isEqualToString:@"ads-rewarded"]) {
                    [weakSelf log:@"autotest: rewarded load + present"];
                    [weakSelf showRewarded];
                }
            });
        }];
    });
}

@end

NS_ASSUME_NONNULL_END
