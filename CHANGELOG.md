## 1.35.0

* Uses native SDK 1.35.0 on Android and 1.35.1 on iOS. This is the first release of this package since 1.33.3, so it brings the native changes of 1.34.0 as well.
* **Banners load when they are about to be seen.** The first request waits until the banner is on screen or close to it and the app is in the foreground. If your app shows the banner only after `onLoad`, set the new `EzoicBannerView(lazyLoadEnabled: false)`: a hidden banner that waits to be seen never loads. See [When a banner loads](README.md#when-a-banner-loads).
* **Banners also request smaller standard sizes** that fit inside `size`, so a 300x250 banner can fill with 300x100 or 300x50. The widget keeps the requested size and centers the creative. Set the new `EzoicBannerView(automaticSizesEnabled: false)` to request only `size`. Sizes that don't fit the widget's space are left out, and a load where none fits fails with native error 3002 (invalid ad unit).
* `EzoicOutstreamAdView`: the player is sized to the widget (16:9, 300 to 640 dp/pt wide) instead of a fixed 640x360. In less than 300x169 dp/pt the load fails with native error 3002 (invalid ad unit).
* InMobi: the SDK starts InMobi itself when Google Mobile Ads hasn't, after the built-in CMP's consent decision, and marks child-directed users as age-restricted. An app where InMobi isn't set up in Google Ad Manager gets InMobi bids through Ezoic's own auction again. If your app runs InMobi with your own account, let it finish starting before `EzoicAds.initialize`.
* iOS: App Tracking Transparency and the US privacy choice are independent. Denied or restricted tracking no longer opts the user out in covered US states, and the notice and settings stay available. An opt-out stored that way before stays until the user changes it or you call `EzoicAds.resetConsent()`. In GDPR regions denied tracking still rejects consent without a dialog.
* iOS: without tracking permission, also before the user answers the prompt, the SDK requests non-personalized ads, sends no publisher-provided ID, uses a temporary device ID, limits Meta's data use and doesn't ask Amazon for bids. This applies with your own CMP too.

## 1.33.3

* Uses native SDK 1.33.3 on both platforms. No Dart API changes.
* Startup requests retry after 1, 2 and 4 seconds when the server cannot be reached or returns a server error (5xx). Blocks and refusals are final. No retry starts after 35 seconds; an unanswered request can keep initialization waiting for about 55 seconds.
* iOS: a Prebid startup failure no longer stops Google ads. Both platforms stop waiting for Prebid after 5 seconds and use it once it is ready.
* If Google Mobile Ads has not started after 35 seconds, `initialize` throws a `PlatformException`. A later call can try again.
* Includes native 1.33.2's banner refresh change: creative age counts while hidden, but refresh still needs a visible ad and one continuous visible second.

## 1.33.2

* Uses native 1.33.1 on both platforms, as in 1.33.1.
* iOS, CocoaPods: the plugin's pod now depends on Google's InMobi adapter `GoogleMobileAdsMediationInMobi` 11.5.0.0 (InMobi SDK 11.5.0) and links it, also with Meta turned off, so CocoaPods builds get InMobi bidding through Google Ad Manager like Swift Package Manager builds and Android (1.33.1 said they did not). No app code is needed.
* iOS: requires Google Mobile Ads 13.3 or later (below 14) on both installation paths.
* iOS: `InMobiSDK.framework` is a dynamic framework. Standard Flutter apps embed it automatically; if you link the plugin only from a framework target, make sure the final app target embeds and signs it.
* iOS: add InMobi's SKAdNetwork ID, `wzmmz9fp6w.skadnetwork`, to `SKAdNetworkItems` in your app's `Info.plist`.
* New `EzoicAds.setContentUrl(String?)` on both platforms sets the content URL sent on Google Ad Manager requests; `null` restores the default (your site URL). It can be called before `initialize`.

## 1.33.1

* Uses native SDK 1.33.1 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.33.1`) and iOS (`EzoicAdsSDK` 1.33.1). No Dart API changes. This is the first release of this package since 1.29.0, so it brings the native changes of 1.30.0 to 1.33.0 as well.
* A banner whose request gets no ad asks again instead of staying empty: up to 3 more times, after 1×, 2× and 4× the refresh interval, and only while the banner is on screen.
* Google Ad Manager requests carry a publisher-provided ID (PPID) and a content URL (your site, `https://<domain>/`). The PPID is a hash of the SDK's per-install id and the domain id; the advertising id is never used. It is withheld under COPPA, for a known child, after a US opt-out, for non-personalized ads, and whenever the region or the consent data can't be read.
* Price-floor steps always end with the zero-floor step, so a request is no longer dropped before its last try.
* iOS: InMobi bids through Google Ad Manager SDK Bidding, as on Android. It needs nothing in the app and does nothing until Ezoic's Google Ad Manager has InMobi mappings for your app.
  * Swift Package Manager: the `EzoicAdsSDK` product of ezoic-swift-sdk-dist 1.33.1 includes Google's InMobi adapter 11.5.0.0 (InMobi SDK 11.5.0, a dynamic framework that Xcode embeds in the app) and needs Google Mobile Ads 13.3 or later.
  * CocoaPods: the plugin's pod does not include the InMobi adapter, so CocoaPods builds don't get InMobi through SDK Bidding.

## 1.29.0

* Uses native SDK 1.29.0 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.29.0`) and iOS (`EzoicAdsSDK` 1.29.0). No Dart API changes.
* Meta Audience Network bids in Ezoic's Google Ad Manager auctions (GAM SDK Bidding) through Google's Meta mediation adapter. It is on by default, needs nothing in the app, and does nothing until Ezoic's Google Ad Manager has Meta mappings for your app. See [Meta Audience Network](README.md#meta-audience-network).
  * Android: `ezoic-ads-sdk` 1.29.0 brings `com.google.ads.mediation:facebook:6.21.0.3` (Meta Audience Network SDK 6.21.0), about 2.4 MB in a minified release APK. To leave it out, exclude `com.google.ads.mediation:facebook` in `configurations.all` in your app's `android/app/build.gradle(.kts)`.
  * iOS, Swift Package Manager: the `EzoicAdsSDK` product of ezoic-swift-sdk-dist 1.29.0 includes Meta (adapter 6.21.1.0, `FBAudienceNetwork` 6.21.1) and links it. There is no way to leave it out with Swift Package Manager; use CocoaPods for that.
  * iOS, CocoaPods: the plugin's pod now depends on `GoogleMobileAdsMediationFacebook` 6.21.1.0 (which brings `FBAudienceNetwork` 6.21.1) and links the adapter itself (`EzoicMetaAdapterLink.swift`, compiled under `EZOIC_INCLUDE_META`), about 7 MB more in a release `Runner.app` (mostly the embedded `FBAudienceNetwork.framework`; about 2.2 MB zipped). `ENV['EZOIC_INCLUDE_META'] = 'false'` at the top of your app's `ios/Podfile` leaves Meta out: no pod, no compilation condition, no adapter reference. The pin is `ezoic.ios_sdk.meta_pod_dependencies` in `pubspec.yaml`, kept apart from `pod_dependencies`, which the podspec always applies; `tool/check_versions.sh --release` checks it against the dist `Package.swift` (tag 6.21.100 is adapter 6.21.1.0).
  * Apps aimed primarily at children under 13 must leave Meta out (Meta's COPPA policy): the Gradle exclude on Android, and CocoaPods with Meta off on iOS.
  * iOS: add Meta's SKAdNetwork IDs, `v9wttpbfk9.skadnetwork` and `n38lu8286q.skadnetwork`, to `SKAdNetworkItems` (both are in [docs.ezoic.com/skadnetworkids.xml](https://docs.ezoic.com/skadnetworkids.xml)).

## 1.28.1

* Uses native SDK 1.28.1 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.28.1`) and iOS (`EzoicAdsSDK` 1.28.1). The native SDK identifies itself with its own User-Agent, `EzoicAppSDK/<version> (Android|iOS <os>)`, on the requests it sends to Ezoic (before: `okhttp/4.12.0` on Android, the CFNetwork default on iOS). No Dart API changes.

## 1.28.0

* Uses native SDK 1.28.0 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.28.0`) and iOS (`EzoicAdsSDK` 1.28.0). Swift Package Manager now gets exactly the pinned iOS version, like CocoaPods (`exact:` instead of `from:` in both `Package.swift` files; `tool/check_versions.sh` enforces it). Before, SwiftPM could resolve a newer native SDK than the one this release was built and tested with.
* `EzoicBannerView`: the native banner now waits for Dart to attach its event handler before it loads (the same `load` handshake as the native and outstream views). Before, an early load result could arrive before Dart was listening, so `onLoad` / `onError` / `onSizeChange` were lost and the widget stayed an empty 300x250 box.
* `EzoicBannerView` and `EzoicOutstreamAdView`: on a no-fill with `collapseOnNoFill`, the widget now shrinks to zero but keeps the native view mounted. Before, collapsing removed the platform view, which destroyed the native ad, so a later refresh could never fill it again.
* `EzoicBannerView`, `EzoicOutstreamAdView` and `EzoicNativeAdView`: changing `adUnitIdentifier` (or the banner's `size`, or `collapseOnNoFill`) now replaces the native ad with one built from the new values and resets the collapsed state. Before, new values were ignored until the widget was rebuilt from scratch. A native ad `adStyle` change still restyles the ad in place.
* `EzoicOutstreamAdView` sizes its own height: 360 (`EzoicOutstreamAdView.defaultHeight`) until the ad loads, then the height reported through `onSizeChange`, and zero when it collapses. Don't wrap it in a fixed-height `SizedBox`: a parent's height overrides the widget's, so it can neither collapse nor take the creative's height. The README example did this and is fixed.
* The banner, native and outstream widgets release their per-view platform channel handler when disposed. Before, each ad view left one handler behind for the life of the engine.
* `EzoicRewardedAd.show()` now throws `EzoicRewardedAdShowException` when the ad wasn't ready or failed to present, matching `EzoicInterstitialAd.show()`'s typed error. It extends `PlatformException` with the same `code`, `message` and `details` as before, so existing `on PlatformException` handlers keep working; `errorCode` is the native `EzoicError` code (`0` when there is none) and `error` is the matching `EzoicRewardedAdError`.
* Android: a rewarded show failure now carries the `EzoicError` code (it was `null`; iOS already sent it). On both platforms `show()` on a rewarded or interstitial ad now completes after `onDismissed` / `onFailedToShow` has run. Before, Android completed `show()` first.
* Ad unit ids with a leading zero (`'012345'`) now get their rewarded and interstitial events on iOS. The plugin sends and names event channels by the canonical id (`'12345'`), which iOS already used. `adUnitIdentifier` on the ad object keeps the value you passed.

* New `EzoicErrorCode.loadInProgress` (3007). Native SDK 1.28.0 answers a second load of an ad view whose previous load is still running with a load failure carrying 3007; the first load still reports its own result. `EzoicBannerView`, `EzoicOutstreamAdView` and `EzoicNativeAdView` drop it: it never reaches `onError`, and the view neither collapses nor tears down. `EzoicInstreamAd.load` is unchanged: the plugin already rejects an overlapping instream load (a `PlatformException`, "already loading") before it reaches native.
* iOS (CocoaPods): the privacy manifests of the native frameworks now reach your app's privacy report. Native SDK 1.28.0 ships a `PrivacyInfo.xcprivacy` inside each static framework (`EzoicAdsSDK`, `EzoicCmpSDK`, `EzoicConsentCore`), but CocoaPods links a static vendored framework without copying any of its files into the app, so the plugin now packages each manifest as a resource bundle (`EzoicAdsSDKPrivacyInfo.bundle`, and `EzoicCmpSDKPrivacyInfo.bundle` / `EzoicConsentCorePrivacyInfo.bundle` from `ezoic_flutter_cmp_sdk`), the way Google Mobile Ads does. Frameworks without a manifest (iOS 1.27.0) get no bundle. Swift Package Manager builds take the manifests from the native package.

## 1.27.0

* iOS: if the user denied App Tracking Transparency, the Ezoic CMP now rejects consent automatically and shows no dialog; it asks again if the user later allows tracking. While tracking is denied (or restricted), `presentConsentIfRequired()` returns `Decided(rejectAll)` (then `AlreadyDecided()` once stored), `presentConsentSettings()` returns `Decided(rejectAll)`, and `isPrivacyOptionsRequired()` is `false`. No Dart API changes.
* Uses native SDK 1.26.0 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.26.0`, unchanged) and 1.27.0 on iOS (CocoaPods builds get exactly 1.27.0; Swift Package Manager resolves `EzoicAdsSDK` 1.27.0+).

## 1.26.0

* Wraps native Ezoic Ads SDK 1.26.0 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.26.0`) and iOS (CocoaPods builds get exactly 1.26.0; Swift Package Manager resolves `EzoicAdsSDK` 1.26.0+). No Dart API changes.
* Banner and outstream bid requests now tell bidders where the ad sits on screen (OpenRTB `banner.pos`). The SDK measures the view when it asks for bids: in view is above the fold, off screen (further down a scroll view, another page) is below the fold, and an anchor reports header or footer. A view not yet in a window sends no position. Nothing to change in your app; ads placed in view get the stronger signal.

## 1.25.0

* Wraps native Ezoic Ads SDK 1.25.0 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.25.0`) and iOS (CocoaPods builds get exactly 1.25.0; Swift Package Manager resolves `EzoicAdsSDK` 1.25.0+). No Dart API changes: `EzoicRewardedAd.load` still takes the ad unit identifier.

## 1.24.0

* Wraps native Ezoic Ads SDK 1.24.0 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.24.0`) and iOS (CocoaPods builds get exactly 1.24.0; Swift Package Manager resolves `EzoicAdsSDK` 1.24.0+).
* The built-in CMP can be left out of Android apps that use another CMP: set `cmpEnabled: false` and exclude `com.ezoic.sdk:ezoic-cmp-sdk` in your app's `android/app/build.gradle(.kts)` (`configurations.all { exclude(group = "com.ezoic.sdk", module = "ezoic-cmp-sdk") }`). The SDK then behaves exactly as with `cmpEnabled: false`, and R8 release builds need no extra rules. See [Using your own CMP](README.md#using-your-own-cmp).
* iOS: the built-in CMP stays in the app (Swift Package Manager and CocoaPods); `cmpEnabled: false` keeps it off.
* New `EzoicAds.isBuiltInCmpIncluded()` (`Future<bool>`): `false` when the Android app excluded `ezoic-cmp-sdk`, `true` otherwise. Tells "removed" apart from "disabled".
* The consent types shared by the ads SDK and the CMP moved to a new native consent core (Android `com.ezoic.sdk:ezoic-consent-core`; iOS `EzoicConsentCore`). No Dart API changes; `Failed(code, message)` keeps its codes (`1001`, `2001`, `4001`, `5002`).
* iOS CocoaPods builds also download `EzoicConsentCore-1.24.0-cocoapods.xcframework.zip` from the ezoic-swift-sdk-dist release, through `ezoic_flutter_cmp_sdk`. The SHA-256 pins in both `pubspec.yaml` files are now one entry per framework (`ezoic.ios_sdk.sha256.<product>`). The plugin references the CMP's provider class so CocoaPods' static link keeps the CMP in the app (the ads binary only finds it at runtime).

## 1.22.3

* Wraps native Ezoic Ads SDK 1.22.3 on Android (`com.ezoic.sdk:ezoic-ads-sdk:1.22.3`) and 1.23.2 on iOS (CocoaPods builds get exactly 1.23.2; Swift Package Manager resolves `EzoicAdsSDK` 1.23.2+). The native Android and iOS SDKs are now versioned separately. There is no 1.22.1 or 1.22.2 of this package: this release contains the native changes since 1.22.0. No Dart API changes.
* Interstitials: an interstitial that Google renders and that is still on screen 20 seconds after it was shown is closed by the native SDK, and `onDismissed` fires as usual. Google decides when its close button appears, and a few video ads withheld it for minutes. Only time the ad is in front counts: time behind a store page or a browser, or with the app in the background, does not. Rewarded ads are never closed this way. Nothing to change in your app.
* Android: a banner or outstream ad won by a Prebid (header bidding) line item is shown at its real size. Before, it could shrink to about 1x1 right after it loaded, so the ad counted as loaded but was not visible.
* iOS: the native SDK adds `EzoicAnchorAd` (a sticky bottom banner). This package does not expose it yet. Banners no longer take slot 20 (or 40, 60, …), which Ezoic serves as the bottom anchor; the 20th banner on a screen gets slot 21.
* The native fix for banners loaded without a size (Android 1.22.2, iOS 1.23.1) does not change this package: `EzoicBannerView` always requests its `size`.

## 1.22.0

* Wraps native Ezoic Ads SDK 1.22.0 on iOS and Android (`com.ezoic.sdk:ezoic-ads-sdk:1.22.0`; Swift Package Manager resolves `EzoicAdsSDK` 1.22.0+).
* iOS CocoaPods builds no longer use the frozen `EzoicAdsSDK` trunk pod. `pod install` downloads the native SDK's XCFrameworks from the [ezoic-swift-sdk-dist release](https://github.com/ezoic/ezoic-swift-sdk-dist/releases), checks their SHA-256, and installs the `PrebidMobile`, `Google-Mobile-Ads-SDK` and `AmazonPublisherServicesSDK` pods they link. CocoaPods builds therefore get the current native SDK again (they were on 1.19.1), and the first `pod install` needs network access to GitHub.
* New sibling package [`ezoic_flutter_cmp_sdk`](ezoic_flutter_cmp_sdk/): the built-in CMP alone, for Ezoic publishers whose app doesn't use Ezoic ads. This package depends on it and re-exports its consent types (`EzoicConsentOutcome` and its cases, `EzoicConsentDecision`), so existing imports keep working. Use one entry point: `EzoicAds` already includes the CMP.
* US-state privacy: in the 15 covered US states the built-in CMP shows a non-blocking "Privacy Preferences" notice once per launch until the user chooses, offers a "Do Not Sell My Information" choice, and writes the IAB GPP keys for the user's state. Ads never wait for it. Nothing to call; `cmpEnabled: false` turns it off with the rest of the CMP.
* `presentConsentSettings()` is region-aware: in a covered US state it opens the US privacy settings (`Decided(acceptAll)` = not opted out, `Decided(rejectAll)` = opted out, `Dismissed` = closed without saving). `presentConsentIfRequired()` returns `NotRequired` there. No new outcome cases.
* New `EzoicAds.isPrivacyOptionsRequired()` (`Future<bool?>`): whether to show a "Privacy choices" entry point that calls `presentConsentSettings()`.
* New `EzoicAds.setAppContent({language, genre})` and `EzoicConfiguration.appPaid`, sent to bidders as OpenRTB `app.content` and `app.paid`.
* `Failed(code, message)` keeps its shape. `code` is still the native error code (`1001`, `2001`, `4001`, `5002`); it is `-1` if a native error carries no code.

## 1.21.0

* Wraps native Ezoic Ads SDK 1.21.0 on iOS and Android (`com.ezoic.sdk:ezoic-ads-sdk:1.21.0`; Swift Package Manager resolves `EzoicAdsSDK` 1.21.0+). CocoaPods installs keep resolving native iOS from CocoaPods trunk (1.19.1 until the final 1.20.0 release lands; 1.21.0 is not on trunk).
* `EzoicBannerView.refreshIntervalSeconds` and `refreshMaxCount` are deprecated and ignored: banners refresh every 30 seconds, or at the interval Ezoic sets for the ad unit. Remove them from your app.
* Android: InMobi now bids in Google Ad Manager auctions through GAM SDK Bidding; the native SDK bundles Google's InMobi adapter, nothing to configure. Google Mobile Ads is now 25.5.0 (was 25.2.0) and the native SDK is built with Kotlin 2.2.21. Your app needs Kotlin 2.2+: with Kotlin 2.1 the plugin fails to compile against Google Mobile Ads 25.5.0. New Flutter apps (Android Gradle Plugin 9) already meet this.
* iOS (native 1.21.0, so Swift Package Manager builds): with `debugEnabled`, `EzoicAds.initialize` logs a warning when `Info.plist` has no `SKAdNetworkItems`, is missing Google's (`cstr6suwn9.skadnetwork`) or InMobi's (`wzmmz9fp6w.skadnetwork`) ID, or has uppercase IDs (Apple ignores them).

## 1.20.0

* iOS: Swift Package Manager support (`ios/ezoic_flutter_sdk/Package.swift`), Flutter's default from 3.44. With SwiftPM the plugin resolves `EzoicAdsSDK` 1.20.0+ from `https://github.com/ezoic/ezoic-swift-sdk-dist`. Your app's iOS deployment target must be 15.0 (new Flutter apps default to 13.0).
* CocoaPods is still supported. The podspec now accepts `EzoicAdsSDK` `~> 1.19, >= 1.19.1`, so CocoaPods builds get native 1.19.1 until 1.20.0 is published to CocoaPods trunk. Trunk becomes read-only on December 2, 2026; later native SDK releases ship only through Swift Package Manager.
* Native iOS SDK 1.20.0 changes only dependencies: Prebid Mobile 3.4.1 and Amazon APS 5.6.6 from their official Swift packages, Google Mobile Ads 13.x. No API changes. Android stays on `com.ezoic.sdk:ezoic-ads-sdk:1.19.1`.
* Requires Flutter 3.41+ (Dart 3.11+), up from Flutter 3.19 (Dart 3.3).

## 1.19.1

* Bump native Ezoic Ads SDK pins to 1.19.1. Android release builds made with Android Gradle Plugin 9 (the default for new Flutter apps) no longer crash at startup with "Failed to create an instance of androidx.work.impl.WorkDatabase". On iOS, consent set with `setGDPRConsent` / `setGPPConsent` now reaches Google Mobile Ads, IMA and Amazon.

## 1.19.0

* Bump native Ezoic Ads SDK pins to 1.19.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.19.0`; iOS `EzoicAdsSDK ~> 1.19.0`). The native SDKs now send COPPA to Google Mobile Ads, IMA and Amazon, keep the device id only while consent allows storage, send a launch pageview for apps that initialize after their first screen, and no longer hold ad requests for 2 s waiting on a pageview id. Android banner and outstream views no longer destroy themselves when scrolled out of a list and reattached.
* `EzoicAds.initialize` no longer fails with "already initialized" (1002) after a hot restart. Concurrent calls share one native initialize, and a failed initialize can be retried.
* `destroy()` on a rewarded or interstitial ad that was never shown now releases the native ad, so the same ad unit can load again.
* `destroy()` on an ad that was already shown no longer stops event delivery to a newer ad for the same unit.
* `EzoicBannerView` now destroys its native banner when removed (Android and iOS).

## 1.18.0

* Bump native Ezoic Ads SDK pins to 1.18.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.18.0`; iOS `EzoicAdsSDK ~> 1.18.0`).
* `EzoicNativeAdView` now renders with the native SDKs' shared template (`EzoicNativeAdTemplateView`), so native ads look the same across Swift, Kotlin, React Native, Flutter and Capacitor apps and gain an "Ad" attribution badge.
* New `adStyle: EzoicNativeAdStyle` parameter restyles the template: background, corner radius, padding, text colors and sizes, call-to-action colors and radius, media height and the ad badge text and colors. Changing it re-renders the ad without reloading. See "Styling native ads" in the README.
* The native SDKs now report an outcome for every rewarded ad load.

## 1.17.0

* Bump native Ezoic Ads SDK pins to 1.17.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.17.0`; iOS `EzoicAdsSDK ~> 1.17.0`).
* `EzoicNativeAdView` now registers its rendered ad view with the native SDK, so native ads are reported as viewed (at least half on screen for one continuous second). No app changes needed.
* Ad reporting is more complete: viewability for every format (interstitial and rewarded at display), an outcome for every demand attempt including no-fills, Amazon fills, and the floor that filled. Full-screen ads and returning from the background no longer count as new pageviews.
* Known limitation: a `trackPageview(screen)` label for the launch screen that arrives more than ~1 s after `initialize` completes (outside a consent prompt) records a second launch pageview. Label the launch screen before `initialize` or as soon as it completes.

## 1.16.0

* Bump native Ezoic Ads SDK pins to 1.16.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.16.0`; iOS `EzoicAdsSDK ~> 1.16.0`).
* `EzoicBannerView` adds optional `refreshIntervalSeconds` (0 = off, minimum 30) and `refreshMaxCount` (0 = no limit, maximum 100). Leave them `null` to follow the Ezoic server setting; banner refresh is off unless the server or the app turns it on.
* Ad loading timeouts, retry limits and full-screen ad expiry can now be tuned from Ezoic's servers, within safe limits; without server settings the behavior matches 1.15.0. Invalid-request and missing-app-id errors now stop a load instead of retrying.

## 1.15.0

* Bump native Ezoic Ads SDK pins to 1.15.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.15.0`; iOS `EzoicAdsSDK ~> 1.15.0`).
* Google Mobile Ads moves to 25.2.0 on Android and 13.x on iOS (Google Mobile Ads 22.x for Android is past Google's sunset date). iOS builds need Xcode 26.2 or later.
* Header-bidding targeting is attached only when the bid clears the floor of each waterfall step, and impression reporting adds click counts, no-fill and creative size.

## 1.13.2

* Bump native Ezoic Ads SDK pins to 1.13.2 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.13.2`; iOS `EzoicAdsSDK ~> 1.13.2`).
* Header-bidding requests now identify Google Mobile Ads and its runtime version as the display manager (OpenRTB `imp.displaymanager` / `imp.displaymanagerver`).

## 1.13.1

* Bump native Ezoic Ads SDK pins to 1.13.1 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.13.1`; iOS `EzoicAdsSDK ~> 1.13.1`).
* iOS: Prebid header-bidding fills (including every `testMode` bid) now render at their real size; the native SDK previously left them as an invisible 1x1 creative.
* iOS: the native XCFramework no longer embeds its own copy of PrebidMobile and Google Mobile Ads, removing the `Class … is implemented in both` launch warnings and ~10 MB from app binaries. `PrebidMobile` is now pinned to 3.2.1 transitively.

## 1.13.0

* Bump native Ezoic Ads SDK pins to 1.13.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.13.0`; iOS `EzoicAdsSDK ~> 1.13.0`). Requires iOS 15.0+ and Xcode 26+.
* Built-in IAB TCF 2.4 consent dialog for users in GDPR regions (`EzoicConfiguration.cmpEnabled`, default `true`; set `false` if you run another CMP). In GDPR regions ad loads wait for a consent decision and fail with `EzoicErrorCode.consentRequired` (5001) if none is made.
* The consent dialog is presented automatically once after `initialize` succeeds (`EzoicConfiguration.autoPresentConsent`, default `true`).
* New consent API: `EzoicAds.presentConsentIfRequired()`, `presentConsentSettings()` (wire it to a persistent "Privacy settings" entry point, as TCF requires), `isConsentRequired()` and `resetConsent()`, with the `EzoicConsentOutcome` sealed class and `EzoicConsentDecision`.
* `EzoicAds.trackPageview([screen])` labels pageviews (and the ads on that screen) per route; `EzoicConfiguration.autoTrackPageviews` (default `true`) turns off the native SDK's own host-screen pageviews.
* Android: `initialize`, rewarded load and interstitial load failures now carry the native `EzoicError` code in `PlatformException.details` (previously the error's string form), matching iOS.
* iOS: the plugin podspec declares `static_framework = true`, so the template `use_frameworks!` Podfile works without `:linkage => :static`.
* `setGDPRConsent` must now be called before `initialize` on every launch (or set `cmpEnabled: false`) for the built-in CMP to stand down.
* README: requirements, git installation, initialization, consent, pageview labelling and error codes.

## 1.11.1

* Pin the native iOS SDK to 1.11.x. Native 1.13.0 introduces a built-in consent dialog that this wrapper cannot yet configure; it will be adopted in wrapper 1.13.0.
* Raise the iOS minimum deployment target to 15.0 (Xcode 27 floor).

## 1.11.0

* `EzoicRewardedAd.show` takes an optional `rewardName`. Pass the reward you offer so rewarded reports can group by that name.
* Closing a rewarded ad before the reward is granted is now reported. Skipped ads show up in rewarded reports.
* Bump native Ezoic Ads SDK pins to 1.11.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.11.0`; iOS `EzoicAdsSDK ~> 1.10` already resolves 1.11.0).

## 1.10.1

* Fix impression reporting: the impression event now reports the ad unit path without the network-code prefix, so rendered app impressions are counted correctly in Ezoic reporting. No API change.
* Bump native Ezoic Ads SDK pins to 1.10.1 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.10.1`; iOS `EzoicAdsSDK ~> 1.10` already resolves 1.10.1).

## 1.10.0

* Rewarded ads now report their lifecycle (request, start, reward granted, close, failed-to-show) so rewarded performance can be tracked per placement. No API change.
* Bump native Ezoic Ads SDK pins to 1.10.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.10.0`, iOS `EzoicAdsSDK ~> 1.10`).

## 1.9.1

* Rewarded ads now pass a server-issued rewarded impression id to Google Mobile Ads as the server-side verification (SSV) `user_id`, so SSV callbacks for rewarded completions can be matched. No API change.
* Bump native Ezoic Ads SDK pins to 1.9.1 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.9.1`, iOS `EzoicAdsSDK ~> 1.9`).

## 1.9.0

* Collapse unfilled banner and outstream ad views (`collapseOnNoFill`, default true). Widgets drop to zero size on a terminal no-fill; `onSizeChange` reports the displayed creative size (or 0×0 when collapsed). Native SDKs keep the previous creative through a failed refresh.
* Bump native Ezoic Ads SDK pins to 1.9.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.9.0`, iOS `EzoicAdsSDK ~> 1.9`).

## 1.8.0

* Bump native Ezoic Ads SDK pins to 1.8.0. `testMode` now also requests $0.00 Ezoic test-ad fill on no-demand auctions (development builds / simulators only); the first auction is still a real auction.

## 1.7.0

* Bump native SDK pins to 1.7.0. Prebid floor gate: the native SDKs now attach Prebid keywords to the GAM request only when the Prebid bid meets the current eb_br rung floor (Google-only requests otherwise), mirroring web adjustHbValues; ad-unit config parses the new `targeting_floors` array parallel to `targeting_hashes`. Prebid Mobile demand is fetched once per load.

## [1.6.1] - 2026-09-02

* Bump native SDK pins to 1.6.1 (AppSDK/BundleId on ad-config requests; imp.ext.ezoic identity echo on auction imps).
- Native SDKs now fit the Prebid creative size to the ad view width before resizing (outstream video fills the frame; no more clipped 640x360 creatives).

## 1.5.0

* Amazon Publisher Services (APS) header bidding passthrough for banner ads. When a placement's remote configuration includes APS parameters, the native SDKs run the Amazon bid alongside Prebid automatically — no Flutter-side changes required.
* Bump the native Ezoic Ads SDK dependency to 1.5.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.5.0`, iOS `EzoicAdsSDK ~> 1.5`).

## 1.4.0

* Add `EzoicOutstreamAdView` (platform-view widget rendering the native outstream video unit with load/error/impression/click/open/close callbacks).
* Add `EzoicInstreamAd` (view-less controller: `load` resolves the GAM VAST ad-tag URL, `getNextAdTagUrl` walks the floor waterfall, `reportImpression` fires the render pixel, `destroy`) wrapping the native multi-use instream video unit.
* Bump the native Ezoic Ads SDK dependency to 1.4.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.4.0`, iOS `EzoicAdsSDK ~> 1.4`).

## 1.3.0

* Add `EzoicNativeAdView` (platform-view widget rendering an SDK-built template native ad with load/error/impression/click/open/close callbacks) wrapping the native 1.3.0 native ad units.
* Bump the native Ezoic Ads SDK dependency to 1.3.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.3.0`, iOS `EzoicAdsSDK ~> 1.3`).

## 1.2.0

* Add `EzoicInterstitialAd` (load/show/destroy + lifecycle callbacks) wrapping the native 1.2.0 interstitial ad units.
* Bump the native Ezoic Ads SDK dependency to 1.2.0 (Android `com.ezoic.sdk:ezoic-ads-sdk:1.2.0`, iOS `EzoicAdsSDK ~> 1.2`).

## 0.0.1

* TODO: Describe initial release.
