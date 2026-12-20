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
            url: "https://github.com/open4id-community/ios-ads-sdk/releases/download/v0.1.0/Open4IDAds-0.1.0.xcframework.zip",
            checksum: "3a8d055ab9027039db81554d08602dcf86df09b1b77560f22514ffc53b09f5fd"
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
