import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ezoic_flutter_sdk/ezoic_flutter_sdk.dart';

import 'support/fake_android_platform_views.dart';

/// Platform-view lifecycle of the ad widgets, against a fake engine: the load
/// handshake (F1), staying mounted while collapsed and recreating on a prop
/// change (F2), the outstream's own height (F3) and releasing the per-view
/// channel handler (F4).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget host(Widget child) => Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: child),
      );

  group('EzoicBannerView', () {
    late FakeAndroidPlatformViews fake;
    setUp(() => fake = FakeAndroidPlatformViews('com.ezoic/ezoic_banner_view_'));
    tearDown(() => fake.tearDown());

    testWidgets('asks native to load only after attaching its handler',
        (tester) async {
      await tester.pumpWidget(host(const EzoicBannerView(adUnitIdentifier: '1')));
      await tester.pump();

      final id = fake.singleViewId;
      expect(fake.channelCalls[id]!.map((c) => c.method), ['load']);
      expect(await fake.hasDartHandler(id), isTrue);
    });

    testWidgets('an early native event after load reaches the callback',
        (tester) async {
      var loaded = false;
      await tester.pumpWidget(host(EzoicBannerView(
        adUnitIdentifier: '1',
        onLoad: () => loaded = true,
      )));
      await tester.pump();

      await fake.sendToDart(fake.singleViewId, 'onLoad');
      expect(loaded, isTrue);
    });

    testWidgets('collapses to zero size but keeps the native view mounted',
        (tester) async {
      await tester.pumpWidget(host(const EzoicBannerView(adUnitIdentifier: '1')));
      await tester.pump();
      final id = fake.singleViewId;

      await fake.sendToDart(id, 'onSizeChange', {'width': 0, 'height': 0});
      await tester.pump();

      expect(tester.getSize(find.byType(AndroidView)), Size.zero);
      expect(find.byType(AndroidView), findsOneWidget);
      expect(fake.disposed, isEmpty);
      expect(fake.views.keys, [id]);

      // A later refresh that fills expands the same native view again.
      await fake.sendToDart(id, 'onSizeChange', {'width': 300, 'height': 250});
      await tester.pump();
      expect(tester.getSize(find.byType(AndroidView)), const Size(300, 250));
      expect(fake.views.keys, [id]);
    });

    // The native banner measures its host again on every refresh, so shrinking
    // to a smaller creative would rule out the requested size from then on.
    testWidgets('a smaller fill keeps the requested size', (tester) async {
      await tester.pumpWidget(host(const EzoicBannerView(adUnitIdentifier: '1')));
      await tester.pump();

      await fake.sendToDart(
          fake.singleViewId, 'onSizeChange', {'width': 300, 'height': 50});
      await tester.pump();
      expect(tester.getSize(find.byType(AndroidView)), const Size(300, 250));
    });

    testWidgets('does not collapse when collapseOnNoFill is false',
        (tester) async {
      await tester.pumpWidget(host(const EzoicBannerView(
        adUnitIdentifier: '1',
        collapseOnNoFill: false,
      )));
      await tester.pump();

      await fake.sendToDart(
          fake.singleViewId, 'onSizeChange', {'width': 0, 'height': 0});
      await tester.pump();
      expect(tester.getSize(find.byType(AndroidView)), const Size(300, 250));
    });

    for (final change in <String, EzoicBannerView>{
      'adUnitIdentifier': const EzoicBannerView(adUnitIdentifier: '2'),
      'size': const EzoicBannerView(
          adUnitIdentifier: '1', size: EzoicBannerSize.banner),
      'collapseOnNoFill':
          const EzoicBannerView(adUnitIdentifier: '1', collapseOnNoFill: false),
      'lazyLoadEnabled':
          const EzoicBannerView(adUnitIdentifier: '1', lazyLoadEnabled: false),
      'automaticSizesEnabled': const EzoicBannerView(
          adUnitIdentifier: '1', automaticSizesEnabled: false),
    }.entries) {
      testWidgets('a ${change.key} change recreates the native banner',
          (tester) async {
        await tester.pumpWidget(
            host(const EzoicBannerView(adUnitIdentifier: '1')));
        await tester.pump();
        final oldId = fake.singleViewId;
        // Collapse first: the new banner must not inherit it.
        await fake.sendToDart(oldId, 'onSizeChange', {'width': 0, 'height': 0});
        await tester.pump();

        await tester.pumpWidget(host(change.value));
        await tester.pump();

        expect(fake.disposed, [oldId]);
        final newId = fake.singleViewId;
        expect(newId, isNot(oldId));
        expect(fake.views[newId]!['adUnitIdentifier'],
            change.value.adUnitIdentifier);
        expect(fake.views[newId]!['size'], change.value.size.toSizeString());
        expect(fake.views[newId]!['collapseOnNoFill'],
            change.value.collapseOnNoFill);
        expect(fake.views[newId]!['lazyLoadEnabled'],
            change.value.lazyLoadEnabled);
        expect(fake.views[newId]!['automaticSizesEnabled'],
            change.value.automaticSizesEnabled);
        expect(fake.channelCalls[newId]!.map((c) => c.method), ['load']);
        expect(tester.getSize(find.byType(AndroidView)),
            Size(change.value.size.width.toDouble(),
                change.value.size.height.toDouble()));
        // The old view's handler is gone; the new one has its own.
        expect(await fake.hasDartHandler(oldId), isFalse);
        expect(await fake.hasDartHandler(newId), isTrue);
      });
    }

    testWidgets('an unchanged rebuild keeps the native banner',
        (tester) async {
      await tester.pumpWidget(host(const EzoicBannerView(adUnitIdentifier: '1')));
      await tester.pump();
      final id = fake.singleViewId;

      await tester.pumpWidget(host(EzoicBannerView(
        adUnitIdentifier: '1',
        onLoad: () {},
      )));
      await tester.pump();

      expect(fake.disposed, isEmpty);
      expect(fake.views.keys, [id]);
    });

    testWidgets('sends the canonical ad unit id', (tester) async {
      await tester
          .pumpWidget(host(const EzoicBannerView(adUnitIdentifier: '0042')));
      await tester.pump();
      expect(fake.views[fake.singleViewId]!['adUnitIdentifier'], '42');
    });

    testWidgets('dispose clears the per-view channel handler',
        (tester) async {
      await tester.pumpWidget(host(const EzoicBannerView(adUnitIdentifier: '1')));
      await tester.pump();
      final id = fake.singleViewId;
      expect(await fake.hasDartHandler(id), isTrue);

      await tester.pumpWidget(host(const SizedBox()));
      await tester.pump();

      expect(fake.disposed, [id]);
      expect(await fake.hasDartHandler(id), isFalse);
    });
  });

  group('EzoicOutstreamAdView', () {
    late FakeAndroidPlatformViews fake;
    setUp(() =>
        fake = FakeAndroidPlatformViews('com.ezoic/ezoic_outstream_ad_view_'));
    tearDown(() => fake.tearDown());

    Widget column(Widget child) => Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 400,
              child: Column(mainAxisSize: MainAxisSize.min, children: [child]),
            ),
          ),
        );

    testWidgets('owns its height: default, then the reported height',
        (tester) async {
      await tester.pumpWidget(
          column(const EzoicOutstreamAdView(adUnitIdentifier: '1')));
      await tester.pump();
      expect(tester.getSize(find.byType(AndroidView)),
          const Size(400, EzoicOutstreamAdView.defaultHeight));

      final id = fake.singleViewId;
      await fake.sendToDart(id, 'onSizeChange', {'width': 400, 'height': 225});
      await tester.pump();
      expect(tester.getSize(find.byType(AndroidView)), const Size(400, 225));
    });

    testWidgets('collapses to zero height and stays mounted', (tester) async {
      await tester.pumpWidget(
          column(const EzoicOutstreamAdView(adUnitIdentifier: '1')));
      await tester.pump();
      final id = fake.singleViewId;

      await fake.sendToDart(id, 'onSizeChange', {'width': 0, 'height': 0});
      await tester.pump();

      expect(tester.getSize(find.byType(AndroidView)).height, 0);
      expect(fake.disposed, isEmpty);
      expect(fake.views.keys, [id]);
    });

    testWidgets('a prop change recreates the ad and resets its height',
        (tester) async {
      await tester.pumpWidget(
          column(const EzoicOutstreamAdView(adUnitIdentifier: '1')));
      await tester.pump();
      final oldId = fake.singleViewId;
      await fake.sendToDart(oldId, 'onSizeChange', {'width': 0, 'height': 0});
      await tester.pump();

      await tester.pumpWidget(
          column(const EzoicOutstreamAdView(adUnitIdentifier: '2')));
      await tester.pump();

      expect(fake.disposed, [oldId]);
      final newId = fake.singleViewId;
      expect(fake.views[newId]!['adUnitIdentifier'], '2');
      expect(tester.getSize(find.byType(AndroidView)).height,
          EzoicOutstreamAdView.defaultHeight);
      expect(await fake.hasDartHandler(oldId), isFalse);
    });

    testWidgets('dispose clears the per-view channel handler',
        (tester) async {
      await tester.pumpWidget(
          column(const EzoicOutstreamAdView(adUnitIdentifier: '1')));
      await tester.pump();
      final id = fake.singleViewId;
      expect(await fake.hasDartHandler(id), isTrue);

      await tester.pumpWidget(column(const SizedBox()));
      await tester.pump();

      expect(await fake.hasDartHandler(id), isFalse);
    });
  });

  group('EzoicNativeAdView', () {
    late FakeAndroidPlatformViews fake;
    setUp(() =>
        fake = FakeAndroidPlatformViews('com.ezoic/ezoic_native_ad_view_'));
    tearDown(() => fake.tearDown());

    Widget sized(Widget child) =>
        host(SizedBox(width: 320, height: 330, child: child));

    testWidgets('dispose clears the per-view channel handler',
        (tester) async {
      await tester
          .pumpWidget(sized(const EzoicNativeAdView(adUnitIdentifier: '1')));
      await tester.pump();
      final id = fake.singleViewId;
      expect(fake.channelCalls[id]!.map((c) => c.method), ['load']);
      expect(await fake.hasDartHandler(id), isTrue);

      await tester.pumpWidget(host(const SizedBox()));
      await tester.pump();

      expect(await fake.hasDartHandler(id), isFalse);
    });

    testWidgets('an ad unit change recreates the native ad', (tester) async {
      await tester
          .pumpWidget(sized(const EzoicNativeAdView(adUnitIdentifier: '1')));
      await tester.pump();
      final oldId = fake.singleViewId;

      await tester
          .pumpWidget(sized(const EzoicNativeAdView(adUnitIdentifier: '2')));
      await tester.pump();

      expect(fake.disposed, [oldId]);
      expect(fake.views[fake.singleViewId]!['adUnitIdentifier'], '2');
      expect(await fake.hasDartHandler(oldId), isFalse);
    });

    testWidgets('a style change restyles without recreating', (tester) async {
      await tester
          .pumpWidget(sized(const EzoicNativeAdView(adUnitIdentifier: '1')));
      await tester.pump();
      final id = fake.singleViewId;

      await tester.pumpWidget(sized(const EzoicNativeAdView(
        adUnitIdentifier: '1',
        adStyle: EzoicNativeAdStyle(cornerRadius: 12),
      )));
      await tester.pump();

      expect(fake.disposed, isEmpty);
      expect(fake.channelCalls[id]!.map((c) => c.method), ['load', 'setStyle']);
    });
  });
}
