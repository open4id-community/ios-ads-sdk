// swift-tools-version:5.9
import PackageDescription

// Public binary distribution of the Open4ID Ads SDK for iOS. Swift sources
// stay private; the binary target fetches the checksum-pinned XCFramework
// from the GitHub Release asset. Google Mobile Ads is declared here and
// attached to the product through the small helper target below, because a
// SwiftPM binaryTarget cannot declare its own target dependencies.
let package = Package(
    name: "Open4IDAds",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "Open4IDAds",
            targets: ["Open4IDAds", "Open4IDAdsGoogleMobileAds", "Open4IDAdsGoogleUserMessagingPlatform"]
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/googleads/swift-package-manager-google-mobile-ads",
            from: "12.0.0"),
        // The 0.3.0 binary's consent flow imports UMP symbols; keep the SDK
        // in the product's target graph so SwiftPM links it for consumers.
        .package(
            url: "https://github.com/googleads/swift-package-manager-google-user-messaging-platform",
            from: "3.0.0")
    ],
    targets: [
        .binaryTarget(
            name: "Open4IDAds",
            url: "https://github.com/open4id-community/ios-ads-sdk/releases/download/v0.3.0/Open4IDAds-0.3.0.xcframework.zip",
            checksum: "c50505aa4730fb425590a4a56d189d5ed8021a458d938373db3d84a23845116e"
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
