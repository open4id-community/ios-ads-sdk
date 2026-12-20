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
            targets: ["Open4IDAds", "Open4IDAdsGoogleMobileAds"]
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/googleads/swift-package-manager-google-mobile-ads",
            from: "12.0.0")
    ],
    targets: [
        .binaryTarget(
            name: "Open4IDAds",
            url: "https://github.com/open4id-community/ios-ads-sdk/releases/download/v0.2.0/Open4IDAds-0.2.0.xcframework.zip",
            checksum: "8143d8c12cd708698a674a6a3a3f1853ea57ae82e835171beb58bcb3241e8ee9"
        ),
        .target(
            name: "Open4IDAdsGoogleMobileAds",
            dependencies: [
                .product(
                    name: "GoogleMobileAds",
                    package: "swift-package-manager-google-mobile-ads")
            ],
            path: "Sources/Open4IDAdsGoogleMobileAds"
        )
    ]
)
