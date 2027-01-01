// Store screenshots and the feature graphic, rendered from the real app with
// fakes (BRE-12, PLATFORM §7.6). Not a check: it writes files and runs only
// when asked:
//   SERENITY_STORE_ASSETS=1 flutter test test/store/store_assets_test.dart
// then `python3 tool/flatten_store_images.py` drops the alpha channel Google
// Play refuses. Output: store/screenshots/<locale>/*.png (1080 × 1920) and
// store/feature-graphic*.png (1024 × 500).
@Tags(['store'])
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_test/serenity_test.dart';

import '../../testing/fakes/fake_dependencies.dart';

final _enabled = Platform.environment['SERENITY_STORE_ASSETS'] == '1';

/// Play's locale folders for the app's languages, with the words each scene
/// needs (the Start button, the feature graphic's lines).
const _locales =
    <
      ({
        Locale locale,
        Locale device,
        String dir,
        String start,
        String title,
        String tagline,
      })
    >[
      (
        locale: Locale('en'),
        device: Locale('en', 'US'),
        dir: 'en-US',
        start: 'Start',
        title: 'Breathe',
        tagline:
            'Box breathing and calm patterns.\nOffline. No ads. No account.',
      ),
      (
        locale: Locale('pt'),
        device: Locale('pt', 'BR'),
        dir: 'pt-BR',
        start: 'Começar',
        title: 'Respirar',
        tagline:
            'Respiração quadrada e ritmos calmos.\n'
            'Offline. Sem anúncios. Sem conta.',
      ),
      (
        locale: Locale('es'),
        device: Locale('es', 'MX'),
        dir: 'es-419',
        start: 'Empezar',
        title: 'Respirar',
        tagline:
            'Respiración cuadrada y ritmos calmos.\n'
            'Sin conexión. Sin anuncios. Sin cuenta.',
      ),
    ];

/// A 1080 × 1920 phone: 360 × 640 logical pixels at 3×, in the phone's own
/// language and region.
void _phone(
  WidgetTester tester,
  Locale device, {
  Brightness brightness = Brightness.light,
}) {
  tester.view
    ..physicalSize = const Size(1080, 1920)
    ..devicePixelRatio = 3;
  tester.platformDispatcher
    ..platformBrightnessTestValue = brightness
    ..textScaleFactorTestValue = 1
    ..localeTestValue = device
    ..localesTestValue = [device];
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Future<void> _save(WidgetTester tester, String path, double ratio) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(goldenBoundaryKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

AppDependencies _deps(BreatheSettings settings) {
  final d = fakeDependencies();
  unawaited(d.settings.save(settings));
  return d;
}

Future<void> _app(
  WidgetTester tester,
  Locale locale,
  AppDependencies dependencies,
) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: goldenBoundaryKey,
      child: BreatheApp(locale: locale, dependencies: dependencies),
    ),
  );
  await tester.pumpAndSettle();
}

/// Starts the selected pattern and moves the session's clock to [at].
Future<void> _startAt(WidgetTester tester, String start, Duration at) async {
  final d = tester.widget<BreatheApp>(find.byType(BreatheApp)).dependencies;
  await tester.scrollUntilVisible(
    find.text(start),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text(start));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  (d.clock as FakeClock).elapse(at);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  setUpAll(loadSerenityFonts);

  for (final l in _locales) {
    final dir = 'store/screenshots/${l.dir}';

    testWidgets('${l.dir}: home', (tester) async {
      _phone(tester, l.device);
      await _app(tester, l.locale, fakeDependencies());
      await _save(tester, '$dir/1-home.png', 3);
    }, skip: !_enabled);

    testWidgets('${l.dir}: shape guide, breathing in', (tester) async {
      _phone(tester, l.device);
      await _app(tester, l.locale, _deps(const BreatheSettings(leadIn: false)));
      await _startAt(tester, l.start, const Duration(milliseconds: 2500));
      await _save(tester, '$dir/2-shape.png', 3);
    }, skip: !_enabled);

    testWidgets('${l.dir}: colour guide, holding', (tester) async {
      _phone(tester, l.device);
      await _app(
        tester,
        l.locale,
        _deps(const BreatheSettings(leadIn: false, guide: GuideStyle.color)),
      );
      await _startAt(tester, l.start, const Duration(seconds: 6));
      await _save(tester, '$dir/3-color.png', 3);
    }, skip: !_enabled);

    testWidgets('${l.dir}: bar guide, dark theme', (tester) async {
      _phone(tester, l.device, brightness: Brightness.dark);
      await _app(
        tester,
        l.locale,
        _deps(const BreatheSettings(leadIn: false, guide: GuideStyle.bar)),
      );
      await _startAt(tester, l.start, const Duration(seconds: 10));
      await _save(tester, '$dir/4-bar-dark.png', 3);
    }, skip: !_enabled);

    testWidgets('${l.dir}: feature graphic', (tester) async {
      tester.view
        ..physicalSize = const Size(1024, 500)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final icon = MemoryImage(File('store/icon-512.png').readAsBytesSync());
      const green = Color(0xFF1E7559);
      await tester.pumpWidget(
        RepaintBoundary(
          key: goldenBoundaryKey,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ColoredBox(
              color: green,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 72),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(56),
                      child: Image(image: icon, width: 280, height: 280),
                    ),
                    const SizedBox(width: 56),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.title,
                            style: const TextStyle(
                              fontFamily: serenityTestFontFamily,
                              fontSize: 64,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            l.tagline,
                            style: const TextStyle(
                              fontFamily: serenityTestFontFamily,
                              fontSize: 28,
                              height: 1.35,
                              color: Color(0xFFBFE8D6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        await precacheImage(icon, tester.element(find.byType(Image)));
      });
      await tester.pumpAndSettle();
      final suffix = l.dir == 'en-US' ? '' : '-${l.dir}';
      await _save(tester, 'store/feature-graphic$suffix.png', 1);
    }, skip: !_enabled);
  }
}
