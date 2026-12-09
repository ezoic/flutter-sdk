/// Reads the native `EzoicError` code that a show or load failure carries in
/// `PlatformException.details`; `0` when there is none.
library;

int parseEzoicErrorCode(Object? details) {
  if (details is int) return details;
  if (details is num) return details.toInt();
  if (details is String) return int.tryParse(details) ?? 0;
  return 0;
}
