#
# CocoaPods spec for the Flutter plugin. Swift Package Manager builds use
# ezoic_flutter_sdk/Package.swift instead.
#
require 'yaml'
load File.join(__dir__, 'ezoic_ios_sdk.rb')

pubspec = YAML.load_file(File.join(__dir__, '..', 'pubspec.yaml'))
# Downloaded and SHA-256-checked at `pod install` (pin: pubspec.yaml ezoic.ios_sdk).
ads_framework = EzoicIosSdk.fetch(__dir__, 'EzoicAdsSDK', 'EzoicAdsSDKBinary')
ads_privacy = EzoicIosSdk.privacy_manifest(__dir__, 'EzoicAdsSDKBinary')
pod_dependencies = pubspec.dig('ezoic', 'ios_sdk', 'pod_dependencies') || {}
if pod_dependencies.empty?
  raise Pod::Informative, 'ezoic_flutter_sdk: pubspec.yaml has no ezoic.ios_sdk.pod_dependencies'
end
meta_pod_dependencies = pubspec.dig('ezoic', 'ios_sdk', 'meta_pod_dependencies') || {}
if meta_pod_dependencies.empty?
  raise Pod::Informative, 'ezoic_flutter_sdk: pubspec.yaml has no ezoic.ios_sdk.meta_pod_dependencies'
end
# Meta Audience Network is on unless the app's Podfile (or the environment of
# `pod install`) sets EZOIC_INCLUDE_META to false. Apps aimed primarily at
# children under 13 must turn it off (Meta's COPPA policy). An unrecognised
# value stops `pod install` rather than guessing.
include_meta =
  case ENV.fetch('EZOIC_INCLUDE_META', '').strip.downcase
  when '', 'true', 'yes', '1' then true
  when 'false', 'no', '0' then false
  else
    raise Pod::Informative,
          "ezoic_flutter_sdk: EZOIC_INCLUDE_META is #{ENV['EZOIC_INCLUDE_META'].inspect}; use 'true' or 'false'"
  end

Pod::Spec.new do |s|
  s.name             = 'ezoic_flutter_sdk'
  s.version          = pubspec['version']
  s.summary          = 'Ezoic Ads SDK for Flutter (Prebid + Google Ad Manager banner, native, interstitial and rewarded ads).'
  s.description      = <<-DESC
Flutter plugin wrapping the native Ezoic Ads SDK. CocoaPods builds vendor
`EzoicAdsSDKBinary.xcframework` (module `EzoicAdsSDKBinary`) from the
ezoic-swift-sdk-dist GitHub release; the CocoaPods trunk pod is not used.
                       DESC
  s.homepage         = 'https://github.com/ezoic/flutter-sdk'
  s.license          = { :type => 'Proprietary', :file => '../LICENSE' }
  s.author           = { 'Ezoic Inc' => 'support@ezoic.com' }
  s.source           = { :path => '.' }
  s.source_files = 'ezoic_flutter_sdk/Sources/ezoic_flutter_sdk/**/*.swift', 'InMobiAdapterLink/*.{c,h}'
  s.public_header_files = 'InMobiAdapterLink/*.h'
  s.dependency 'Flutter'
  s.vendored_frameworks = ads_framework
  # The framework's PrivacyInfo.xcprivacy (from native 1.28.0), in a resource
  # bundle so it reaches the app's privacy report (see
  # EzoicIosSdk.privacy_manifest).
  s.resource_bundles = { 'EzoicAdsSDKPrivacyInfo' => [ads_privacy] } if ads_privacy
  # EzoicAdsSDKBinary imports the consent core, EzoicConsentCoreBinary, and
  # finds the CMP, EzoicCmpSDKBinary, at runtime. The ezoic_flutter_cmp_sdk pod
  # is the only one that vendors both, so an app that also uses that package
  # links one copy of each. The plugin's Swift references the CMP's provider
  # class so the static link includes the CMP (EzoicFlutterSdkPlugin.swift).
  s.dependency 'ezoic_flutter_cmp_sdk'

  # The pods the binary links, from pubspec.yaml ezoic.ios_sdk.pod_dependencies
  # (pod -> module: PrebidMobile -> PrebidMobile, Google-Mobile-Ads-SDK ->
  # GoogleMobileAds, AmazonPublisherServicesSDK -> DTBiOSSDK). The `-cocoapods`
  # build links the app's copies instead of embedding them, and PrebidMobile's
  # Swift ABI isn't library-evolution stable, so Prebid and APS are exact pins.
  pod_dependencies.each { |name, requirement| s.dependency name, requirement.to_s }
  s.platform = :ios, '15.0'
  s.static_framework = true

  # Flutter.framework does not contain a i386 slice.
  xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386',
               'SWIFT_ACTIVE_COMPILATION_CONDITIONS' => '$(inherited) EZOIC_INCLUDE_INMOBI' }

  # Meta Audience Network, from pubspec.yaml ezoic.ios_sdk.meta_pod_dependencies
  # (GoogleMobileAdsMediationFacebook: Google's Meta adapter, module
  # MetaAdapter, which brings FBAudienceNetwork). The `-cocoapods` ads binary
  # doesn't link the adapter, and Google Mobile Ads creates it by class name
  # only, so EzoicMetaAdapterLink.swift references the class under
  # EZOIC_INCLUDE_META, and the plugin's register(with:) uses that reference,
  # which makes the static link include the adapter with or without -ObjC.
  # With Meta off there is no pod, no condition and no reference: no Meta
  # code in the app.
  if include_meta
    meta_pod_dependencies.each { |name, requirement| s.dependency name, requirement.to_s }
    xcconfig['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] += ' EZOIC_INCLUDE_META'
  end
  s.pod_target_xcconfig = xcconfig
  s.swift_version = '5.9'
end
