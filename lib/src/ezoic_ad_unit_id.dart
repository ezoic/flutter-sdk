/// Canonical form of an Ezoic ad unit identifier.
library;

/// Returns the canonical form of [adUnitIdentifier]: the decimal integer the
/// native SDKs parse it to (`"012345"` becomes `"12345"`, `" 42 "` becomes
/// `"42"`). A value that is not a decimal integer is returned unchanged, and
/// the native side rejects it as before.
///
/// Both native SDKs take the ad unit as an integer. iOS keys its loaded ads
/// and names their event channels by that integer, while Android used the
/// string as sent. Sending and naming everything by the canonical form keeps
/// Dart, Android and iOS on the same channel name, so an id written with a
/// leading zero no longer loses its events on iOS.
String canonicalAdUnitIdentifier(String adUnitIdentifier) {
  final trimmed = adUnitIdentifier.trim();
  if (!_decimalInteger.hasMatch(trimmed)) return adUnitIdentifier;
  final parsed = int.tryParse(trimmed, radix: 10);
  return parsed?.toString() ?? adUnitIdentifier;
}

final RegExp _decimalInteger = RegExp(r'^[+-]?[0-9]+$');
