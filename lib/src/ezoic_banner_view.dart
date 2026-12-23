import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

import 'ezoic_ad_collapse.dart';
import 'ezoic_ad_unit_id.dart';
import 'ezoic_banner_size.dart';
import 'ezoic_consent.dart';

/// Error delivered to [EzoicBannerView.onError] when a banner fails to load.
class EzoicBannerError {
  final String message;

  /// Native `EzoicError` code. [EzoicErrorCode.consentRequired] (5001) means
  /// GDPR applies and the user has not made a consent choice yet.
  final int code;
  const EzoicBannerError(this.message, this.code);
}

/// Builds the per-view method-call handler that routes banner lifecycle events
/// from the platform channel to the supplied callbacks.
///
/// Factored out of [EzoicBannerView] so the dispatch logic can be exercised in
/// unit tests without instantiating a platform view (platform-view creation is
/// not available in plain widget tests). Unknown methods are ignored.
@visibleForTesting
Future<dynamic> Function(MethodCall call) createEzoicBannerMethodCallHandler({
  VoidCallback? onLoad,
  void Function(EzoicBannerError error)? onError,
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
        onError?.call(EzoicBannerError(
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
/// native banner load.
///
/// The load handshake matters: the native view is created before Dart's
/// `onPlatformViewCreated` runs, and both native SDKs can report a result (a
/// synchronous failure, or a fast fill) before Dart attaches its handler. So
/// the native side waits for this `load` call, which is sent only after the
/// handler is attached. The outgoing `load` future is intentionally unawaited
/// and its errors are swallowed so a platform-side failure never surfaces as an
/// unhandled rejection; the failure is instead delivered through `onError`.
///
/// Factored out of [EzoicBannerView] so the attach-then-load seam can be
/// exercised in unit tests without instantiating a platform view.
@visibleForTesting
void attachEzoicBannerChannel(
  MethodChannel channel, {
  VoidCallback? onLoad,
  void Function(EzoicBannerError error)? onError,
  VoidCallback? onImpression,
  VoidCallback? onClick,
  VoidCallback? onOpen,
  VoidCallback? onClose,
  void Function(double width, double height)? onSizeChange,
}) {
  channel.setMethodCallHandler(createEzoicBannerMethodCallHandler(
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

/// A native Ezoic banner ad, embedded via a platform view.
///
/// Renders an `AndroidView` on Android and a `UiKitView` on iOS, forwarding
/// the native banner lifecycle callbacks to the supplied handlers. The widget
/// sizes itself to the requested [size]. When a load does not fill and
/// [collapseOnNoFill] is true, the widget collapses to zero size; the native
/// banner stays mounted, so a later refresh that fills expands it again.
///
/// A creative smaller than [size] is centered in the widget, which keeps the
/// requested size so that later refreshes can still fill it.
///
/// Changing [adUnitIdentifier], [size], [collapseOnNoFill], [lazyLoadEnabled]
/// or [automaticSizesEnabled] replaces the native banner with a new one built
/// from the new values.
class EzoicBannerView extends StatefulWidget {
  /// The Ezoic ad unit identifier. Crosses the bridge as a string and is
  /// coerced to a native `Int`.
  final String adUnitIdentifier;

  /// The requested banner size. Defaults to [EzoicBannerSize.mediumRectangle].
  final EzoicBannerSize size;

  /// Collapse the widget when a load fails and no ad is displayed.
  ///
  /// Defaults to `true`. Set to `false` to keep the reserved [size] on a
  /// no-fill.
  final bool collapseOnNoFill;

  /// Wait to request the first ad until the banner is on screen or close to it
  /// and the app is in the foreground.
  ///
  /// Defaults to `true`. Set to `false` when the app shows the banner only
  /// after [onLoad]: a hidden banner that waits to be seen never loads.
  final bool lazyLoadEnabled;

  /// Also request smaller standard sizes that fit inside [size].
  ///
  /// Defaults to `true`. Set to `false` to request only [size].
  final bool automaticSizesEnabled;

  /// Ignored. Ezoic sets the banner refresh interval.
  @Deprecated('Ignored: Ezoic sets the banner refresh interval.')
  final int? refreshIntervalSeconds;

  /// Ignored. Ezoic sets the maximum number of banner refreshes.
  @Deprecated('Ignored: Ezoic sets the banner refresh limit.')
  final int? refreshMaxCount;

  /// Called when the banner successfully loads.
  final VoidCallback? onLoad;

  /// Called when the banner fails to load.
  final void Function(EzoicBannerError error)? onError;

  /// Called when the banner records an impression.
  final VoidCallback? onImpression;

  /// Called when the banner is clicked.
  final VoidCallback? onClick;

  /// Called when the banner presents a full-screen overlay.
  final VoidCallback? onOpen;

  /// Called when a presented full-screen overlay is dismissed.
  final VoidCallback? onClose;

  /// Called when the displayed ad size changes.
  ///
  /// Reports the creative size in dp/pt after a successful load, or `0, 0`
  /// when the view collapses.
  final void Function(double width, double height)? onSizeChange;

  const EzoicBannerView({
    super.key,
    required this.adUnitIdentifier,
    this.size = EzoicBannerSize.mediumRectangle,
    this.collapseOnNoFill = true,
    this.lazyLoadEnabled = true,
    this.automaticSizesEnabled = true,
    @Deprecated('Ignored: Ezoic sets the banner refresh interval.')
    this.refreshIntervalSeconds,
    @Deprecated('Ignored: Ezoic sets the banner refresh limit.')
    this.refreshMaxCount,
    this.onLoad,
    this.onError,
    this.onImpression,
    this.onClick,
    this.onOpen,
    this.onClose,
    this.onSizeChange,
  });

  @override
  State<EzoicBannerView> createState() => _EzoicBannerViewState();
}

class _EzoicBannerViewState extends State<EzoicBannerView> {
  static const String _viewType = 'com.ezoic/ezoic_banner_view';

  bool _collapsed = false;
  MethodChannel? _channel;

  /// The creation parameters as one value. A change means a different native
  /// banner, so it keys the platform view (Flutter recreates a platform view
  /// only on a key or view-type change, never for new creation params).
  static String _identity(EzoicBannerView w) =>
      '${canonicalAdUnitIdentifier(w.adUnitIdentifier)}'
      '|${w.size.toSizeString()}|${w.collapseOnNoFill}'
      '|${w.lazyLoadEnabled}|${w.automaticSizesEnabled}';

  Map<String, dynamic> get _creationParams => {
        'adUnitIdentifier': canonicalAdUnitIdentifier(widget.adUnitIdentifier),
        'size': widget.size.toSizeString(),
        'collapseOnNoFill': widget.collapseOnNoFill,
        'lazyLoadEnabled': widget.lazyLoadEnabled,
        'automaticSizesEnabled': widget.automaticSizesEnabled,
      };

  @override
  void didUpdateWidget(EzoicBannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_identity(oldWidget) != _identity(widget)) {
      // The keyed platform view is replaced; the old banner's state and its
      // channel handler go with it.
      _detachChannel();
      _collapsed = false;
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
    // A view created for props that have since changed (or after dispose) is
    // already on its way out; don't let it take over the handler.
    if (!mounted || identity != _identity(widget)) return;
    _detachChannel();
    final channel = MethodChannel('com.ezoic/ezoic_banner_view_$id');
    _channel = channel;
    attachEzoicBannerChannel(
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
    final collapsed = shouldCollapse(
      collapseOnNoFill: widget.collapseOnNoFill,
      height: height,
    );
    if (collapsed != _collapsed && mounted) {
      setState(() => _collapsed = collapsed);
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

    // Collapsed: zero size, but the platform view stays mounted. Removing it
    // would destroy the native banner, and with it the refresh that can fill
    // it later.
    return SizedBox(
      width: _collapsed ? 0 : widget.size.width.toDouble(),
      height: _collapsed ? 0 : widget.size.height.toDouble(),
      child: platformView,
    );
  }
}
