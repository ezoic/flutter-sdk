import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A minimal stand-in for the engine side of Android platform views, after
/// Flutter's own test fake (packages/flutter/test/services/
/// fake_platform_views.dart, which isn't exported). It answers the
/// `flutter/platform_views` calls an `AndroidView` makes, so the widget gets a
/// real `onPlatformViewCreated`, and records which views exist.
///
/// It also stands in for each created view's per-view channel
/// (`<channelPrefix><id>`), recording the calls Dart makes on it (`load`).
class FakeAndroidPlatformViews {
  FakeAndroidPlatformViews(this.channelPrefix) {
    _messenger.setMockMethodCallHandler(
        SystemChannels.platform_views, _onPlatformViewsCall);
  }

  /// The per-view channel name without the view id, e.g.
  /// `com.ezoic/ezoic_banner_view_`.
  final String channelPrefix;

  /// Live views: id → decoded creation params.
  final Map<int, Map<Object?, Object?>> views = {};

  /// Ids of views the framework disposed.
  final List<int> disposed = [];

  /// Calls Dart made on each view's channel, by view id.
  final Map<int, List<MethodCall>> channelCalls = {};

  int _textureId = 0;

  static TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  static const _codec = StandardMethodCodec();

  /// The only live view's id.
  int get singleViewId => views.keys.single;

  String channelName(int id) => '$channelPrefix$id';

  /// Sends [method] from "native" to the Dart handler on view [id]'s channel.
  /// Returns the encoded reply: null when no Dart handler is attached.
  Future<ByteData?> sendToDart(int id, String method, [Object? args]) async {
    ByteData? reply;
    await _messenger.handlePlatformMessage(
      channelName(id),
      _codec.encodeMethodCall(MethodCall(method, args)),
      (ByteData? data) => reply = data,
    );
    return reply;
  }

  /// Whether Dart has a handler attached to view [id]'s channel.
  Future<bool> hasDartHandler(int id) async =>
      await sendToDart(id, '__probe__') != null;

  void tearDown() {
    _messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    for (final id in channelCalls.keys) {
      _messenger.setMockMethodCallHandler(
          MethodChannel(channelName(id)), null);
    }
  }

  Future<Object?> _onPlatformViewsCall(MethodCall call) async {
    switch (call.method) {
      case 'create':
        final args = call.arguments as Map<Object?, Object?>;
        final id = args['id']! as int;
        final params = args['params'] as Uint8List?;
        views[id] = params == null
            ? const {}
            : const StandardMessageCodec()
                .decodeMessage(ByteData.sublistView(params)) as Map<Object?, Object?>;
        final calls = channelCalls[id] = [];
        _messenger.setMockMethodCallHandler(MethodChannel(channelName(id)),
            (call) async {
          calls.add(call);
          return null;
        });
        return _textureId++;
      case 'dispose':
        final args = call.arguments as Map<Object?, Object?>;
        final id = args['id']! as int;
        views.remove(id);
        disposed.add(id);
        return null;
      case 'resize':
        final args = call.arguments as Map<Object?, Object?>;
        return {'width': args['width'], 'height': args['height']};
      default:
        return null;
    }
  }
}
