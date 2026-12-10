// Links Google's Meta Audience Network adapter into CocoaPods builds.
//
// Google Mobile Ads creates mediation adapters by class name only, and the
// `-cocoapods` ads binary doesn't reference the adapter, so without a
// reference here the static link would leave it (and FBAudienceNetwork) out.
// `EzoicFlutterSdkPlugin.register` uses `_ezoicMetaAdapterClass`, so the
// linker loads this file's object file even without `-ObjC`; the class
// reference then pulls the adapter in.
// The podspec sets EZOIC_INCLUDE_META, and adds the
// GoogleMobileAdsMediationFacebook pod, only while Meta is on (the default;
// ENV['EZOIC_INCLUDE_META'] = 'false' in the app's Podfile turns it off).
// Swift Package Manager builds never set it: there the `EzoicAdsSDK` product
// of ezoic-swift-sdk-dist links the adapter itself.
#if EZOIC_INCLUDE_META
import MetaAdapter

/// Not API: referenced only to link Google's Meta adapter.
public let _ezoicMetaAdapterClass: AnyClass = GADMediationAdapterFacebook.self
#endif
