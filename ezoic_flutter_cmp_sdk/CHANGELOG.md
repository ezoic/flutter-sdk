## 1.35.0

* Uses native SDK 1.35.0 on Android and 1.35.1 on iOS, which include the native changes of 1.34.0. No CMP API changes and no ads SDKs in this package.
* iOS: App Tracking Transparency and the US privacy choice are independent. Denied or restricted tracking no longer opts the user out in covered US states, and the notice and settings stay available. An opt-out stored that way before stays until the user changes it or you call `EzoicCmp.resetConsent()`. In GDPR regions denied tracking still rejects consent without a dialog.

## 1.33.3

* Uses native SDK 1.33.3 on both platforms. No CMP API changes and no ads SDKs in this package.
* Released together with `ezoic_flutter_sdk` 1.33.3, which adds startup retries and time limits and lets Google ads start without Prebid on iOS.

## 1.33.2

* Uses native 1.33.1 on both platforms. No CMP API changes: released together with `ezoic_flutter_sdk` 1.33.2, which adds InMobi to iOS CocoaPods builds and a content URL API. This package includes no ads SDKs.

## 1.33.1

* Uses native SDK 1.33.1 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.33.1`) and iOS (`EzoicCmpSDK` 1.33.1). No CMP API changes: released together with `ezoic_flutter_sdk` 1.33.1.

## 1.29.0

* Uses native SDK 1.29.0 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.29.0`) and iOS (`EzoicCmpSDK` 1.29.0). No CMP API changes: released together with `ezoic_flutter_sdk` 1.29.0, which adds Meta Audience Network. This package doesn't include Meta.

## 1.28.1

* Uses native SDK 1.28.1 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.28.1`) and iOS (`EzoicCmpSDK` 1.28.1). The native CMP identifies itself with its own User-Agent, `EzoicAppSDK/<version> (Android|iOS <os>)`, on the requests it sends to Ezoic. No CMP API changes: released together with `ezoic_flutter_sdk` 1.28.1.

## 1.28.0

* Uses native SDK 1.28.0 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.28.0`) and iOS (`EzoicCmpSDK` 1.28.0). Swift Package Manager now gets exactly the pinned iOS version (`exact:` instead of `from:` in `Package.swift`). No CMP API changes: released together with `ezoic_flutter_sdk` 1.28.0.

* iOS (CocoaPods): the `EzoicCmpSDK` and `EzoicConsentCore` privacy manifests (`PrivacyInfo.xcprivacy`, shipped inside the static frameworks from native SDK 1.28.0) are packaged as resource bundles (`EzoicCmpSDKPrivacyInfo.bundle`, `EzoicConsentCorePrivacyInfo.bundle`) so they reach the app's privacy report. CocoaPods copies no files out of a static vendored framework. Frameworks without a manifest get no bundle.

## 1.27.0

* iOS: if the user denied App Tracking Transparency, the Ezoic CMP now rejects consent automatically and shows no dialog; it asks again if the user later allows tracking. While tracking is denied (or restricted), `presentConsentIfRequired()` returns `Decided(rejectAll)` (then `AlreadyDecided()` once stored), `presentConsentSettings()` returns `Decided(rejectAll)`, and `isPrivacyOptionsRequired()` is `false` (`isConsentRequired()` too, once stored). No CMP API changes: released together with `ezoic_flutter_sdk` 1.27.0.
* Uses native SDK 1.26.0 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.26.0`, unchanged) and 1.27.0 on iOS (`EzoicCmpSDK`; Swift Package Manager resolves 1.27.0+).

## 1.26.0

* Wraps the native Ezoic CMP 1.26.0 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.26.0`) and iOS (`EzoicCmpSDK`; Swift Package Manager resolves 1.26.0+). No CMP API changes: released together with `ezoic_flutter_sdk` 1.26.0.

## 1.25.0

* Wraps the native Ezoic CMP 1.25.0 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.25.0`) and iOS (`EzoicCmpSDK`; Swift Package Manager resolves 1.25.0+). No CMP API changes: released together with `ezoic_flutter_sdk` 1.25.0.

## 1.24.0

* Wraps the native Ezoic CMP 1.24.0 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.24.0`) and iOS (`EzoicCmpSDK`; Swift Package Manager resolves 1.24.0+). No CMP API changes: released together with `ezoic_flutter_sdk` 1.24.0.
* The consent types the CMP and the ads SDK share moved to a new native consent core (Android `com.ezoic.sdk:ezoic-consent-core`, a dependency of `ezoic-cmp-sdk`; iOS `EzoicConsentCore`). Nothing to change in your app. iOS CocoaPods builds now also download `EzoicConsentCore-1.24.0-cocoapods.xcframework.zip` (SHA-256 pinned in `pubspec.yaml` under `ezoic.ios_sdk.sha256`, now one entry per framework), and this pod vendors it for `ezoic_flutter_sdk` too.
* Android: an app using `ezoic_flutter_sdk` may exclude the native `ezoic-cmp-sdk` (see that package's README). This package then stays in the app with its native CMP missing: release builds still pass R8, and `EzoicCmp` calls fail with a `PlatformException` instead of crashing. Using `EzoicCmp` in such an app is not supported.

## 1.22.3

* Wraps the native Ezoic CMP 1.22.3 on Android (`com.ezoic.sdk:ezoic-cmp-sdk:1.22.3`) and 1.23.2 on iOS (`EzoicCmpSDK`). The native Android and iOS SDKs are now versioned separately. No CMP changes: released together with `ezoic_flutter_sdk` 1.22.3. There is no 1.22.1 or 1.22.2 of this package.

## 1.22.0

* First release. Wraps the native Ezoic CMP 1.22.0 (`com.ezoic.sdk:ezoic-cmp-sdk:1.22.0` on Android; `EzoicCmpSDK` from [ezoic-swift-sdk-dist](https://github.com/ezoic/ezoic-swift-sdk-dist) on iOS, through Swift Package Manager or the vendored CocoaPods XCFramework).
* `EzoicCmp`: `initialize`, `presentConsentIfRequired`, `presentConsentSettings`, `isConsentRequired`, `isPrivacyOptionsRequired` and `resetConsent`, with the same outcomes as `EzoicAds` in `ezoic_flutter_sdk`.
* The consent outcome types (`EzoicConsentOutcome` and its cases, `EzoicConsentDecision`) live here; `ezoic_flutter_sdk` re-exports them.
