import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_test/serenity_test.dart';

import 'fakes/fake_dependencies.dart';

/// One golden per variant of the whole app, as a user sees it: [BreatheApp]
/// over [dependencies] (fakes by default) in [locale], after [act]. Images go
/// to `goldens/<file>.<variant>.png` next to the test. Uses serenity_test's
/// variants, fonts and boundary, so CI's Linux runner renders the same bytes.
/// [settle] false pumps a fixed time instead of settling (a running
/// session's guide never settles).
void testAppGoldens(
  String description, {
  required String file,
  AppDependencies Function()? dependencies,
  Locale locale = const Locale('en'),
  ValueVariant<GoldenVariant>? variants,
  Future<void> Function(WidgetTester tester)? act,
  List<LocalizationsDelegate<Object?>>? localizationsDelegates,
  bool settle = true,
}) {
  final all = variants ?? goldenVariants();
  setUpAll(loadSerenityFonts);
  testWidgets(
    description,
    (tester) async {
      final variant = all.currentValue!;
      applyVariant(tester, variant);
      await tester.pumpWidget(
        RepaintBoundary(
          key: goldenBoundaryKey,
          child: BreatheApp(
            locale: locale,
            localizationsDelegates: localizationsDelegates,
            dependencies: (dependencies ?? fakeDependencies)(),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await act?.call(tester);
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
      }
      await expectGolden(file, variant);
    },
    variant: all,
    tags: 'golden',
  );
}
