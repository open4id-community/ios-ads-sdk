// swift-tools-version:5.9
import PackageDescription

// Public binary distribution of the Open4ID Ads SDK for iOS. Swift sources
// stay private; the binary targets fetch the checksum-pinned XCFrameworks
// from the GitHub Release assets. Google Mobile Ads and the User Messaging
// Platform are declared here and attached to the products through the small
// helper targets below, because a SwiftPM binaryTarget cannot declare its own
// target dependencies.
let package = Package(
    name: "Open4IDAds",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "Open4IDAds",
            targets: ["Open4IDAds", "Open4IDAdsGoogleMobileAds", "Open4IDAdsGoogleUserMessagingPlatform"]
        ),
        .library(
            name: "Open4IDAdsBridge",
            targets: [
                "Open4IDAdsBridge",
                "Open4IDAds",
                "Open4IDAdsGoogleMobileAds",
                "Open4IDAdsGoogleUserMessagingPlatform"
            ]
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/googleads/swift-package-manager-google-mobile-ads",
            from: "12.0.0"),
        // The 0.3.0+ binary's consent flow imports UMP symbols; keep the SDK
        // in the product's target graph so SwiftPM links it for consumers.
        .package(
            url: "https://github.com/googleads/swift-package-manager-google-user-messaging-platform",
            from: "3.0.0")
    ],
    targets: [
        .binaryTarget(
            name: "Open4IDAds",
            url: "https://github.com/open4id-community/ios-ads-sdk/releases/download/v0.4.0/Open4IDAds-0.4.0.xcframework.zip",
            checksum: "b697ec0225be28e789d8f227d0f0fec00f67fdd2f7a521629ee7cf8face595f8"
        ),
        .binaryTarget(
            name: "Open4IDAdsBridge",
            url: "https://github.com/open4id-community/ios-ads-sdk/releases/download/v0.4.0/Open4IDAdsBridge-0.4.0.xcframework.zip",
            checksum: "93a2f4727da944c2b2105cc5fe64a19704f6e1a22a7201380ccbd997c56ed057"
        ),
        .target(
            name: "Open4IDAdsGoogleMobileAds",
            dependencies: [
                .product(
                    name: "GoogleMobileAds",
                    package: "swift-package-manager-google-mobile-ads")
            ],
            path: "Sources/Open4IDAdsGoogleMobileAds"
        ),
        .target(
            name: "Open4IDAdsGoogleUserMessagingPlatform",
            dependencies: [
                .product(
                    name: "GoogleUserMessagingPlatform",
                    package: "swift-package-manager-google-user-messaging-platform")
            ],
            path: "Sources/Open4IDAdsGoogleUserMessagingPlatform"
        )
    ]
)
