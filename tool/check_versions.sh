#!/usr/bin/env bash
# Checks that both packages and their native pins agree.
#
#   tool/check_versions.sh            versions and native pins line up
#   tool/check_versions.sh --release  also: the iOS SHA-256 pins are real and
#                                     match the release assets, the pod pins
#                                     match ezoic-swift-sdk-dist's Package.swift
#                                     at the native tag, Maven Central has the
#                                     Android pins, and the tag
#                                     (GITHUB_REF_NAME or --tag vX.Y.Z) matches
#
# The native Android and iOS SDKs are versioned separately (for example
# Android 1.22.3 with iOS 1.23.2), so neither has to equal the package
# version. Both packages must pin the same native release on each platform.
#
#   --dist-manifest <file>  compare the pod pins with a local Package.swift
#                           instead of downloading it (also without --release)
set -euo pipefail
cd "$(dirname "$0")/.."
. tool/ios_sdk_pin.sh

release=false
tag=${GITHUB_REF_NAME:-}
dist_manifest=
while [ $# -gt 0 ]; do
  case "$1" in
    --release) release=true ;;
    --tag) tag=$2; shift ;;
    --dist-manifest) dist_manifest=$2; shift ;;
    *) echo "usage: $0 [--release] [--tag vX.Y.Z] [--dist-manifest <Package.swift>]" >&2; exit 64 ;;
  esac
  shift
done

errors=0
fail() { echo "error: $*" >&2; errors=$((errors + 1)); }

version_of() { awk '$1 == "version:" { print $2; exit }' "$1"; }

ads_version=$(version_of pubspec.yaml)
cmp_version=$(version_of ezoic_flutter_cmp_sdk/pubspec.yaml)
[ "$ads_version" = "$cmp_version" ] ||
  fail "ezoic_flutter_sdk is $ads_version but ezoic_flutter_cmp_sdk is $cmp_version"

# iOS: ezoic.ios_sdk.version, the ezoic-swift-sdk-dist release.
native=$(pin_get pubspec.yaml version)
[ -n "$native" ] || fail "pubspec.yaml has no ezoic.ios_sdk.version"
[ "$(pin_get ezoic_flutter_cmp_sdk/pubspec.yaml version)" = "$native" ] ||
  fail "the two ezoic.ios_sdk.version pins differ"

# Android: the ads package's Maven coordinate; the CMP package pins the same.
android_native=$(sed -nE 's/.*"com\.ezoic\.sdk:ezoic-ads-sdk:([^"]+)".*/\1/p' android/build.gradle.kts | head -1)
[[ "$android_native" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
  fail "android/build.gradle.kts doesn't depend on ezoic-ads-sdk:X.Y.Z (found '$android_native')"
grep -q "\"com.ezoic.sdk:ezoic-cmp-sdk:$android_native\"" ezoic_flutter_cmp_sdk/android/build.gradle.kts ||
  fail "ezoic_flutter_cmp_sdk/android/build.gradle.kts doesn't depend on ezoic-cmp-sdk:$android_native"
# Swift Package Manager must resolve exactly the pinned release (a `from:`
# range would float to a newer native SDK than CocoaPods and Android get).
for manifest in ios/ezoic_flutter_sdk/Package.swift ezoic_flutter_cmp_sdk/ios/ezoic_flutter_cmp_sdk/Package.swift; do
  grep -q "ezoic-swift-sdk-dist.git\", exact: \"$native\"" "$manifest" ||
    fail "$manifest doesn't pin ezoic-swift-sdk-dist to exact: \"$native\""
done

# Every vendored asset has a SHA-256 pin (the podspecs refuse to install
# without one).
for entry in "${IOS_SDK_PACKAGES[@]}"; do
  read -r pubspec product <<<"$entry"
  [[ "$(sha_get "$pubspec" "$product")" =~ ^[0-9a-f]{64}$ ]] ||
    fail "$pubspec has no 64-character ezoic.ios_sdk.sha256.$product"
done

cmp -s ios/ezoic_ios_sdk.rb ezoic_flutter_cmp_sdk/ios/ezoic_ios_sdk.rb ||
  fail "ios/ezoic_ios_sdk.rb and ezoic_flutter_cmp_sdk/ios/ezoic_ios_sdk.rb differ"

# The podspec declares the pods only from pubspec.yaml, so the pins can't fork.
for pod in "${IOS_SDK_PODS[@]}"; do
  [ -n "$(pod_get pubspec.yaml "$pod")" ] ||
    fail "pubspec.yaml ezoic.ios_sdk.pod_dependencies has no $pod"
  ! grep -qE "s\.dependency +['\"]$pod['\"]" ios/ezoic_flutter_sdk.podspec ||
    fail "ios/ezoic_flutter_sdk.podspec pins $pod itself; declare it in pubspec.yaml ezoic.ios_sdk.pod_dependencies"
done
grep -q "'pod_dependencies'" ios/ezoic_flutter_sdk.podspec ||
  fail "ios/ezoic_flutter_sdk.podspec doesn't read ezoic.ios_sdk.pod_dependencies"
# Meta's pods: only in meta_pod_dependencies, which the podspec applies while
# Meta is on (pod_dependencies are applied unconditionally).
for pod in "${IOS_SDK_META_PODS[@]}"; do
  [ -n "$(pod_get pubspec.yaml "$pod" meta_pod_dependencies)" ] ||
    fail "pubspec.yaml ezoic.ios_sdk.meta_pod_dependencies has no $pod"
  [ -z "$(pod_get pubspec.yaml "$pod")" ] ||
    fail "pubspec.yaml ezoic.ios_sdk.pod_dependencies has $pod; it belongs in meta_pod_dependencies only"
  ! grep -qE "s\.dependency +['\"]$pod['\"]" ios/ezoic_flutter_sdk.podspec ||
    fail "ios/ezoic_flutter_sdk.podspec pins $pod itself; declare it in pubspec.yaml ezoic.ios_sdk.meta_pod_dependencies"
done
grep -q "'meta_pod_dependencies'" ios/ezoic_flutter_sdk.podspec ||
  fail "ios/ezoic_flutter_sdk.podspec doesn't read ezoic.ios_sdk.meta_pod_dependencies"

# check_pod_pins <dist Package.swift>: the pods match what the native release
# was built against (Prebid and APS exact, Google Mobile Ads the same minimum,
# Google's Meta adapter exact). Google tags its mediation adapter Swift
# packages A.B.(C*100+D) for adapter A.B.C.D: 6.21.100 is
# GoogleMobileAdsMediationFacebook 6.21.1.0.
check_pod_pins() {
  local manifest=$1 want got
  got=$(sed -nE 's#.*prebid-mobile-ios-sdk(\.git)?", exact: "([^"]+)".*#\2#p' "$manifest" | head -1)
  want=$(pod_get pubspec.yaml PrebidMobile)
  [ -n "$got" ] && [ "$got" = "$want" ] ||
    fail "PrebidMobile is '$want' in pubspec.yaml but '$got' in ezoic-swift-sdk-dist $native"
  got=$(sed -nE 's#.*swift-package-manager-amazon-aps(\.git)?", exact: "([^"]+)".*#\2#p' "$manifest" | head -1)
  want=$(pod_get pubspec.yaml AmazonPublisherServicesSDK)
  [ -n "$got" ] && [ "$got" = "$want" ] ||
    fail "AmazonPublisherServicesSDK is '$want' in pubspec.yaml but '$got' in ezoic-swift-sdk-dist $native"
  # GMA spans two lines in the manifest: the package URL, then the range.
  got=$(grep -A2 'swift-package-manager-google-mobile-ads' "$manifest" |
    sed -nE 's#.*"([0-9]+\.[0-9]+)\.[0-9]+" *\.\.<.*#\1#p' | head -1)
  want=$(pod_get pubspec.yaml Google-Mobile-Ads-SDK | sed -nE 's#^~> *([0-9]+\.[0-9]+)(\..*)?$#\1#p')
  [ -n "$got" ] && [ "$got" = "$want" ] ||
    fail "Google-Mobile-Ads-SDK minimum is '$want' in pubspec.yaml but '$got' in ezoic-swift-sdk-dist $native"
  got=$(sed -nE 's#.*googleads-mobile-ios-mediation-meta(\.git)?", exact: "([0-9]+)\.([0-9]+)\.([0-9]+)".*#\2 \3 \4#p' "$manifest" |
    head -1 | awk 'NF == 3 { printf "%s.%s.%d.%d\n", $1, $2, int($3 / 100), $3 % 100 }')
  want=$(pod_get pubspec.yaml GoogleMobileAdsMediationFacebook meta_pod_dependencies)
  [ -n "$got" ] && [ "$got" = "$want" ] ||
    fail "GoogleMobileAdsMediationFacebook is '$want' in pubspec.yaml but '$got' (from the googleads-mobile-ios-mediation-meta tag) in ezoic-swift-sdk-dist $native"
  got=$(sed -nE 's#.*googleads-mobile-ios-mediation-inmobi(\.git)?", exact: "([0-9]+)\.([0-9]+)\.([0-9]+)".*#\2 \3 \4#p' "$manifest" |
    head -1 | awk 'NF == 3 { printf "%s.%s.%d.%d\n", $1, $2, int($3 / 100), $3 % 100 }')
  want=$(pod_get pubspec.yaml GoogleMobileAdsMediationInMobi)
  [ -n "$got" ] && [ "$got" = "$want" ] ||
    fail "GoogleMobileAdsMediationInMobi is '$want' in pubspec.yaml but '$got' in the native distribution $native"
}

if [ -n "$dist_manifest" ]; then
  check_pod_pins "$dist_manifest"
elif $release; then
  manifest=$(mktemp)
  url=https://raw.githubusercontent.com/ezoic/ezoic-swift-sdk-dist/$native/Package.swift
  if curl -fsSL --retry 3 -o "$manifest" "$url"; then
    check_pod_pins "$manifest"
  else
    fail "could not download $url"
  fi
  rm -f "$manifest"
fi

if $release; then
  if [ -n "$tag" ] && [ "$tag" != "v$ads_version" ]; then
    fail "tag $tag doesn't match package version $ads_version"
  fi
  for entry in "${IOS_SDK_PACKAGES[@]}"; do
    read -r pubspec product <<<"$entry"
    pinned=$(sha_get "$pubspec" "$product")
    if ! [[ "$pinned" =~ ^[0-9a-f]{64}$ ]]; then
      fail "$pubspec ezoic.ios_sdk.sha256.$product is '$pinned'; run tool/pin_ios_sdk.sh $native"
      continue
    fi
    url=$(ios_sdk_url "$product" "$native")
    actual=$(sha256_of_url "$url") || { fail "could not download $url"; continue; }
    [ "$actual" = "$pinned" ] || fail "$url is $actual, $pubspec pins $pinned"
  done
  # The Android pins must be published too.
  for artifact in ezoic-ads-sdk ezoic-cmp-sdk ezoic-consent-core; do
    url=https://repo.maven.apache.org/maven2/com/ezoic/sdk/$artifact/$android_native/$artifact-$android_native.pom
    curl -fsSL --retry 3 -o /dev/null "$url" || fail "$url is not on Maven Central"
  done
fi

if [ "$errors" -gt 0 ]; then
  exit 1
fi
echo "ezoic_flutter_sdk and ezoic_flutter_cmp_sdk $ads_version on native Android $android_native, iOS $native: consistent"
