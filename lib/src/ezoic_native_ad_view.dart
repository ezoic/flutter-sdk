import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

import 'ezoic_ad_unit_id.dart';
import 'ezoic_consent.dart';
import 'ezoic_native_ad_style.dart';

/// Error delivered to [EzoicNativeAdView.onError] when a native ad fails to
/// load.
class EzoicNativeAdError {
  final String message;

  /// Native `EzoicError` code. [EzoicErrorCode.consentRequired] (5001) means
  /// GDPR applies and the user has not made a consent choice yet.
  final int code;
  const EzoicNativeAdError(this.message, this.code);
}

/// Builds the per-view method-call handler that routes native ad lifecycle
/// events from the platform channel to the supplied callbacks.
///
/// Factored out of [EzoicNativeAdView] so the dispatch logic can be exercised
/// in unit tests without instantiating a platform view (platform-view creation
/// is not available in plain widget tests). Unknown methods are ignored.
@visibleForTesting
Future<dynamic> Function(MethodCall call) createEzoicNativeAdMethodCallHandler({
  VoidCallback? onLoad,
  void Function(EzoicNativeAdError error)? onError,
  VoidCallback? onImpression,
  VoidCallback? onClick,
  VoidCallback? onOpen,
  VoidCallback? onClose,
}) {
  return (MethodCall call) async {
    switch (call.method) {
      case 'onLoad':
        onLoad?.call();
        break;
      case 'onError':
        final args =
            (call.arguments as Map?)?.cast<String, dynamic>() ?? const {};
        final code = (args['code'] as num?)?.toInt() ?? 0;
        // Not a failure: an extra load while one runs; the running load
        // reports its own result. The native side drops it too.
        if (code == EzoicErrorCode.loadInProgress) break;
        onError?.call(EzoicNativeAdError(
          args['message'] as String? ?? 'Unknown error',
          code,
        ));
        break;
      case 'onImpression':
        onImpression?.call();
        break;
      case 'onClick':
        onClick?.call();
        break;
      case 'onOpen':
        onOpen?.call();
        break;
      case 'onClose':
        onClose?.call();
        break;
    }
  };
}

/// Attaches the per-view method-call handler to [channel] and then triggers the
/// native ad load.
///
/// The load handshake matters: both native SDKs can fail synchronously inside
/// their load call (e.g. the SDK is not initialized), so the load must not
/// start until the handler is attached — otherwise the `onError` invocation
/// fires before Dart is listening and is silently dropped. The outgoing `load`
/// future is intentionally unawaited and its errors are swallowed so a
/// platform-side failure never surfaces as an unhandled rejection; the failure
/// is instead delivered through the `onError` handler.
///
/// Factored out of [EzoicNativeAdView] so the attach-then-load seam can be
/// exercised in unit tests without instantiating a platform view.
@visibleForTesting
void attachEzoicNativeAdChannel(
  MethodChannel channel, {
  VoidCallback? onLoad,
  void Function(EzoicNativeAdError error)? onError,
  VoidCallback? onImpression,
  VoidCallback? onClick,
  VoidCallback? onOpen,
  VoidCallback? onClose,
}) {
  channel.setMethodCallHandler(createEzoicNativeAdMethodCallHandler(
    onLoad: onLoad,
    onError: onError,
    onImpression: onImpression,
    onClick: onClick,
    onOpen: onOpen,
    onClose: onClose,
  ));
  unawaited(channel.invokeMethod<void>('load').catchError((_) {}));
}

/// An Ezoic native ad, embedded via a platform view.
///
/// The native SDK loads a native ad and renders it in its template (an "Ad"
/// label, icon, headline, advertiser, media, body and call-to-action button),
/// styled by [adStyle], forwarding the lifecycle callbacks to the supplied
/// handlers.
///
/// Platform views fill their parent's constraints, so size the ad by wrapping
/// it in a [SizedBox] (or another constrained parent):
///
/// ```dart
/// SizedBox(
///   height: 320,
///   child: EzoicNativeAdView(
///     adUnitIdentifier: '12345',
///     onLoad: () => debugPrint('native loaded'),
///   ),
/// )
/// ```
class EzoicNativeAdView extends StatefulWidget {
  /// The Ezoic ad unit identifier. Crosses the bridge as a string and is
  /// coerced to a native `Int`.
  final String adUnitIdentifier;

  /// Colors, text sizes, corner radius and more for the ad template. A change
  /// re-renders the ad that is showing without loading a new one.
  final EzoicNativeAdStyle adStyle;

  /// Called when the native ad successfully loads.
  final VoidCallback? onLoad;

  /// Called when the native ad fails to load.
  final void Function(EzoicNativeAdError error)? onError;

  /// Called when the native ad records an impression.
  final VoidCallback? onImpression;

  /// Called when the native ad is clicked.
  final VoidCallback? onClick;

  /// Called when a click on the native ad presents a full-screen overlay.
  final VoidCallback? onOpen;

  /// Called when a presented full-screen overlay is dismissed.
  final VoidCallback? onClose;

  const EzoicNativeAdView({
    super.key,
    required this.adUnitIdentifier,
    this.adStyle = const EzoicNativeAdStyle(),
    this.onLoad,
    this.onError,
    this.onImpression,
    this.onClick,
    this.onOpen,
    this.onClose,
  });

  @override
  State<EzoicNativeAdView> createState() => _EzoicNativeAdViewState();
}

class _EzoicNativeAdViewState extends State<EzoicNativeAdView> {
  static const String _viewType = 'com.ezoic/ezoic_native_ad_view';

  MethodChannel? _channel;

  /// Keys the platform view: a new ad unit needs a new native ad. A style
  /// change doesn't; it goes through `setStyle`.
  String get _adUnitId => canonicalAdUnitIdentifier(widget.adUnitIdentifier);

  Map<String, dynamic> get _creationParams => {
        'adUnitIdentifier': _adUnitId,
        'adStyle': widget.adStyle.toMap(),
      };

  @override
  void didUpdateWidget(EzoicNativeAdView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (canonicalAdUnitIdentifier(oldWidget.adUnitIdentifier) != _adUnitId) {
      // The keyed platform view is replaced and the new one is created with
      // the current style.
      _detachChannel();
    } else if (widget.adStyle != oldWidget.adStyle) {
      unawaited(_channel
          ?.invokeMethod<void>('setStyle', widget.adStyle.toMap())
          .catchError((_) {}));
    }
  }

  @override
  void dispose() {
    _detachChannel();
    super.dispose();
  }

  void _detachChannel() {
    _channel?.setMethodCallHandler(null);
    _channel = null;
  }

  void _onPlatformViewCreated(int id, String adUnitId) {
    if (!mounted || adUnitId != _adUnitId) return;
    _detachChannel();
    final channel = MethodChannel('com.ezoic/ezoic_native_ad_view_$id');
    _channel = channel;
    attachEzoicNativeAdChannel(
      channel,
      onLoad: () => widget.onLoad?.call(),
      onError: (error) => widget.onError?.call(error),
      onImpression: () => widget.onImpression?.call(),
      onClick: () => widget.onClick?.call(),
      onOpen: () => widget.onOpen?.call(),
      onClose: () => widget.onClose?.call(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adUnitId = _adUnitId;
    final key = ValueKey<String>(adUnitId);
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidView(
        key: key,
        viewType: _viewType,
        creationParams: _creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: (id) => _onPlatformViewCreated(id, adUnitId),
      );
    }
    return UiKitView(
      key: key,
      viewType: _viewType,
      creationParams: _creationParams,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: (id) => _onPlatformViewCreated(id, adUnitId),
    );
  }
}
