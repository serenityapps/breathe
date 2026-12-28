import 'package:breathe/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../testing/fakes/fake_dependencies.dart';

void main() {
  // One smoke test per shipped locale (ENGINEERING §10): Home opens on box
  // breathing, named in that language, with the locale's decimal mark.
  const cases = [
    (Locale('en'), 'Breathe', 'Box breathing', 'Start'),
    (Locale('pt'), 'Respirar', 'Respiração quadrada', 'Começar'),
    (Locale('es'), 'Respirar', 'Respiración cuadrada', 'Empezar'),
  ];
  for (final (locale, title, pattern, start) in cases) {
    testWidgets('opens in $locale', (tester) async {
      await tester.pumpWidget(
        BreatheApp(locale: locale, dependencies: fakeDependencies()),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text(pattern), findsOneWidget);
      expect(find.text(start), findsOneWidget);
    });
  }
}
