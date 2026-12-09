// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ezoic_flutter_sdk",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "ezoic-flutter-sdk", targets: ["ezoic_flutter_sdk"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        // Native Ezoic Ads SDK (pre-built XCFramework + Prebid / GMA / APS
        // transitive packages). Kept in lockstep with the plugin version.
        // Exact, like the CocoaPods pin (pubspec.yaml ezoic.ios_sdk.version) and
        // the Android Maven pin, so Swift Package Manager can't resolve a newer
        // native release than the one this plugin was built and tested with.
        // tool/check_versions.sh enforces `exact:` and the matching version.
        // TODO(1.28.0): move to exact "1.28.0" once ezoic-swift-sdk 1.28.0 is
        // on ezoic-swift-sdk-dist (with tool/pin_ios_sdk.sh 1.28.0).
        .package(url: "https://github.com/ezoic/ezoic-swift-sdk-dist.git", exact: "1.27.0")
    ],
    targets: [
        .target(
            name: "ezoic_flutter_sdk",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "EzoicAdsSDK", package: "ezoic-swift-sdk-dist")
            ]
        )
    ]
)
