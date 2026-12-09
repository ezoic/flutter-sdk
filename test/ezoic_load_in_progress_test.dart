import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ezoic_flutter_sdk/ezoic_flutter_sdk.dart';

import 'support/fake_android_platform_views.dart';

/// Native 1.28.0 reports `EzoicError.LoadInProgress` (3007) to an extra
/// `loadAd()` while a load runs; the running load reports its own result. The
/// ad views treat it as no event: no onError, no collapse, no teardown.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('EzoicErrorCode.loadInProgress is the native code', () {
    expect(EzoicErrorCode.loadInProgress, 3007);
  });

  const inProgress = MethodCall('onError', {'message': 'busy', 'code': 3007});
  const realFailure = MethodCall('onError', {'message': 'no fill', 'code': 1});

  test('the banner handler drops 3007 and still reports other errors', () async {
    final errors = <int>[];
    final handler =
        createEzoicBannerMethodCallHandler(onError: (e) => errors.add(e.code));
    await handler(inProgress);
    await handler(realFailure);
    expect(errors, [1]);
  });

  test('the outstream handler drops 3007', () async {
    final errors = <int>[];
    final handler = createEzoicOutstreamAdMethodCallHandler(
        onError: (e) => errors.add(e.code));
    await handler(inProgress);
    await handler(realFailure);
    expect(errors, [1]);
  });

  test('the native ad handler drops 3007', () async {
    final errors = <int>[];
    final handler = createEzoicNativeAdMethodCallHandler(
        onError: (e) => errors.add(e.code));
    await handler(inProgress);
    await handler(realFailure);
    expect(errors, [1]);
  });

  group('banner widget', () {
    late FakeAndroidPlatformViews fake;
    setUp(() => fake = FakeAndroidPlatformViews('com.ezoic/ezoic_banner_view_'));
    tearDown(() => fake.tearDown());

    testWidgets('3007 then the running load filling: no error, no collapse',
        (tester) async {
      final events = <String>[];
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: EzoicBannerView(
            adUnitIdentifier: '1',
            onError: (e) => events.add('error ${e.code}'),
            onLoad: () => events.add('load'),
          ),
        ),
      ));
      await tester.pump();
      final id = fake.singleViewId;

      await fake.sendToDart(id, 'onError', {'message': 'busy', 'code': 3007});
      await fake.sendToDart(id, 'onLoad');
      await fake.sendToDart(id, 'onSizeChange', {'width': 300, 'height': 250});
      await tester.pump();

      expect(events, ['load']);
      expect(tester.getSize(find.byType(AndroidView)), const Size(300, 250));
      expect(fake.disposed, isEmpty);
    });
  });
}
