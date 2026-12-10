import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ezoic_flutter_sdk/ezoic_flutter_sdk.dart';
import 'package:ezoic_flutter_sdk/src/ezoic_ad_unit_id.dart';

/// Ad unit ids are canonicalised before they cross the bridge or name an
/// event channel, so Dart, Android and iOS (which keys by the parsed Int)
/// agree on "012345" == "12345".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('canonicalAdUnitIdentifier', () {
    test('drops leading zeros and surrounding whitespace', () {
      expect(canonicalAdUnitIdentifier('012345'), '12345');
      expect(canonicalAdUnitIdentifier('000'), '0');
      expect(canonicalAdUnitIdentifier(' 42 '), '42');
      expect(canonicalAdUnitIdentifier('+7'), '7');
    });

    test('leaves canonical ids alone', () {
      expect(canonicalAdUnitIdentifier('12345'), '12345');
    });

    test('leaves non-decimal ids unchanged for native to reject', () {
      expect(canonicalAdUnitIdentifier('abc'), 'abc');
      expect(canonicalAdUnitIdentifier('0x10'), '0x10');
      expect(canonicalAdUnitIdentifier('1.5'), '1.5');
      expect(canonicalAdUnitIdentifier(''), '');
    });
  });

  const mainChannel = MethodChannel('com.ezoic/ezoic_flutter_sdk');
  const codec = StandardMethodCodec();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Future<void> sendEvent(String channel, String method) =>
      messenger.handlePlatformMessage(
        channel,
        codec.encodeMethodCall(MethodCall(method)),
        (ByteData? _) {},
      );

  tearDown(() => messenger.setMockMethodCallHandler(mainChannel, null));

  test('rewarded: a leading-zero id loads, shows and listens canonically',
      () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(mainChannel, (call) async {
      calls.add(call);
      return null;
    });

    final ad = await EzoicRewardedAd.load('012345');
    addTearDown(ad.destroy);
    expect(ad.adUnitIdentifier, '012345');
    var shown = false;
    ad.onShown = () => shown = true;

    // iOS names the channel after the parsed Int.
    await sendEvent('com.ezoic/ezoic_rewarded_ad_12345', 'onShown');
    expect(shown, isTrue);

    ad.destroy();
    await pumpEventQueue();
    expect(
      calls.map((c) => (c.arguments as Map)['adUnitIdentifier']),
      ['12345', '12345'],
    );
  });

  test('interstitial: a leading-zero id loads, shows and listens canonically',
      () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(mainChannel, (call) async {
      calls.add(call);
      if (call.method == 'showInterstitialAd') {
        await sendEvent('com.ezoic/ezoic_interstitial_ad_12345', 'onDismissed');
      }
      return null;
    });

    final ad = await EzoicInterstitialAd.load('012345');
    var dismissed = false;
    ad.onDismissed = () => dismissed = true;
    await ad.show();

    expect(dismissed, isTrue);
    expect(
      calls.map((c) => (c.arguments as Map)['adUnitIdentifier']),
      ['12345', '12345'],
    );
  });
}
