// Google Mobile Ads creates this static adapter by class name. Referencing
// it keeps it linked without -ObjC. SwiftPM's ads product links it itself.
#if EZOIC_INCLUDE_INMOBI
/// Not API: referenced only to link Google's InMobi adapter.
public let _ezoicInMobiAdapterClass = EzoicFlutterInMobiAdapterClass()
#endif
