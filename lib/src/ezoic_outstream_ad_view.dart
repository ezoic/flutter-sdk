import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

import 'ezoic_ad_collapse.dart';
import 'ezoic_ad_unit_id.dart';
import 'ezoic_consent.dart';

/// Error delivered to [EzoicOutstreamAdView.onError] when an outstream ad fails
/// to load.
class EzoicOutstreamAdError {
  final String message;

  /// Native `EzoicError` code. [EzoicErrorCode.consentRequired] (5001) means
  /// GDPR applies and the user has not made a consent choice yet.
  final int code;
  const EzoicOutstreamAdError(this.message, this.code);
}

/// Builds the per-view method-call handler that routes outstream ad lifecycle
/// events from the platform channel to the supplied callbacks.
///
/// Factored out of [EzoicOutstreamAdView] so the dispatch logic can be exercised
/// in unit tests without instantiating a platform view (platform-view creation
/// is not available in plain widget tests). Unknown methods are ignored.
@visibleForTesting
Future<dynamic> Function(MethodCall call)
    createEzoicOutstreamAdMethodCallHandler({
  VoidCallback? onLoad,
  void Function(EzoicOutstreamAdError error)? onError,
  VoidCallback? onImpression,
  VoidCallback? onClick,
  VoidCallback? onOpen,
  VoidCallback? onClose,
  void Function(double width, double height)? onSizeChange,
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
        onError?.call(EzoicOutstreamAdError(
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
      case 'onSizeChange':
        final size = parseSizeChangeArguments(call.arguments);
        onSizeChange?.call(size.width, size.height);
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
/// Factored out of [EzoicOutstreamAdView] so the attach-then-load seam can be
/// exercised in unit tests without instantiating a platform view.
@visibleForTesting
void attachEzoicOutstreamAdChannel(
  MethodChannel channel, {
  VoidCallback? onLoad,
  void Function(EzoicOutstreamAdError error)? onError,
  VoidCallback? onImpression,
  VoidCallback? onClick,
  VoidCallback? onOpen,
  VoidCallback? onClose,
  void Function(double width, double height)? onSizeChange,
}) {
  channel.setMethodCallHandler(createEzoicOutstreamAdMethodCallHandler(
    onLoad: onLoad,
    onError: onError,
    onImpression: onImpression,
    onClick: onClick,
    onOpen: onOpen,
    onClose: onClose,
    onSizeChange: onSizeChange,
  ));
  unawaited(channel.invokeMethod<void>('load').catchError((_) {}));
}

/// An Ezoic outstream video ad, embedded via a platform view.
///
/// Outstream is a content-embedded video unit: the native SDK
/// (`EzoicOutstreamAdView` on both platforms) renders the video creative inline
/// through Google Ad Manager, forwarding the lifecycle callbacks to the
/// supplied handlers. Unlike the native ad unit there is no separate ad object
/// — the platform-view IS the ad.
///
/// The widget fills the available width and sets its own height: the height
/// the native SDK reports through [onSizeChange] once an ad loads, and
/// [defaultHeight] until then. When a load does not fill and [collapseOnNoFill]
/// is true, the height drops to zero (the native view stays mounted). Don't
/// wrap it in a fixed-height parent: a parent's tight height overrides the
/// widget's own, so it can neither collapse nor take the creative's height.
///
/// The player is 16:9 and sized to the widget. It needs at least 300x169 dp/pt;
/// a smaller widget fails with native error 3002 (invalid ad unit) through [onError].
///
/// ```dart
/// EzoicOutstreamAdView(
///   adUnitIdentifier: '12345',
///   onLoad: () => debugPrint('outstream loaded'),
///   onSizeChange: (width, height) =>
///       debugPrint('outstream size $width x $height'),
/// )
/// ```
///
/// Changing [adUnitIdentifier] or [collapseOnNoFill] replaces the native ad
/// with a new one built from the new values.
class EzoicOutstreamAdView extends StatefulWidget {
  /// The height before the native SDK reports the creative's size: the
  /// outstream player is at most 640x360.
  static const double defaultHeight = 360;

  /// The Ezoic ad unit identifier. Crosses the bridge as a string and is
  /// coerced to a native `Int`.
  final String adUnitIdentifier;

  /// Collapse the widget when a load fails and no ad is displayed.
  ///
  /// Defaults to `true`. Set to `false` to keep the widget's height on a
  /// no-fill.
  final bool collapseOnNoFill;

  /// Called when the outstream ad successfully loads.
  final VoidCallback? onLoad;

  /// Called when the outstream ad fails to load.
  final void Function(EzoicOutstreamAdError error)? onError;

  /// Called when the outstream ad records an impression.
  final VoidCallback? onImpression;

  /// Called when the outstream ad is clicked.
  final VoidCallback? onClick;

  /// Called when a click on the outstream ad presents a full-screen overlay.
  final VoidCallback? onOpen;

  /// Called when a presented full-screen overlay is dismissed.
  final VoidCallback? onClose;

  /// Called when the displayed ad size changes.
  ///
  /// Reports the creative size in dp/pt after a successful load, or `0, 0`
  /// when the view collapses. The widget takes the reported height.
  final void Function(double width, double height)? onSizeChange;

  const EzoicOutstreamAdView({
    super.key,
    required this.adUnitIdentifier,
    this.collapseOnNoFill = true,
    this.onLoad,
    this.onError,
    this.onImpression,
    this.onClick,
    this.onOpen,
    this.onClose,
    this.onSizeChange,
  });

  @override
  State<EzoicOutstreamAdView> createState() => _EzoicOutstreamAdViewState();
}

class _EzoicOutstreamAdViewState extends State<EzoicOutstreamAdView> {
  static const String _viewType = 'com.ezoic/ezoic_outstream_ad_view';

  bool _collapsed = false;

  /// The last non-zero height the native SDK reported, or null before one.
  double? _reportedHeight;
  MethodChannel? _channel;

  /// The creation parameters as one value; keys the platform view so a change
  /// recreates the native ad (see EzoicBannerView).
  static String _identity(EzoicOutstreamAdView w) =>
      '${canonicalAdUnitIdentifier(w.adUnitIdentifier)}|${w.collapseOnNoFill}';

  Map<String, dynamic> get _creationParams => {
        'adUnitIdentifier': canonicalAdUnitIdentifier(widget.adUnitIdentifier),
        'collapseOnNoFill': widget.collapseOnNoFill,
      };

  @override
  void didUpdateWidget(EzoicOutstreamAdView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_identity(oldWidget) != _identity(widget)) {
      _detachChannel();
      _collapsed = false;
      _reportedHeight = null;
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

  void _onPlatformViewCreated(int id, String identity) {
    if (!mounted || identity != _identity(widget)) return;
    _detachChannel();
    final channel = MethodChannel('com.ezoic/ezoic_outstream_ad_view_$id');
    _channel = channel;
    attachEzoicOutstreamAdChannel(
      channel,
      onLoad: () => widget.onLoad?.call(),
      onError: (error) => widget.onError?.call(error),
      onImpression: () => widget.onImpression?.call(),
      onClick: () => widget.onClick?.call(),
      onOpen: () => widget.onOpen?.call(),
      onClose: () => widget.onClose?.call(),
      onSizeChange: _handleSizeChange,
    );
  }

  void _handleSizeChange(double width, double height) {
    widget.onSizeChange?.call(width, height);
    if (!mounted) return;
    final collapsed = shouldCollapse(
      collapseOnNoFill: widget.collapseOnNoFill,
      height: height,
    );
    final reported = height > 0 ? height : _reportedHeight;
    if (collapsed != _collapsed || reported != _reportedHeight) {
      setState(() {
        _collapsed = collapsed;
        _reportedHeight = reported;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final identity = _identity(widget);
    final key = ValueKey<String>(identity);
    final Widget platformView;
    if (defaultTargetPlatform == TargetPlatform.android) {
      platformView = AndroidView(
        key: key,
        viewType: _viewType,
        creationParams: _creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: (id) => _onPlatformViewCreated(id, identity),
      );
    } else {
      platformView = UiKitView(
        key: key,
        viewType: _viewType,
        creationParams: _creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: (id) => _onPlatformViewCreated(id, identity),
      );
    }

    // Collapsed: zero height, but the platform view stays mounted so the
    // native ad survives (removing it would destroy the native view).
    return SizedBox(
      height: _collapsed
          ? 0
          : (_reportedHeight ?? EzoicOutstreamAdView.defaultHeight),
      child: platformView,
    );
  }
}
