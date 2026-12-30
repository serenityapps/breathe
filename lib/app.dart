import 'package:breathe/app_dependencies.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/routing/routes.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';

/// The app's root: core's [SerenityShell] (Settings → Appearance, core's
/// strings, the Back label) with the app's strings in en, pt and es and
/// [AppDependencies] in an [AppScope].
class BreatheApp extends StatelessWidget {
  const BreatheApp({
    super.key,
    required this.dependencies,
    this.locale,
    this.localizationsDelegates,
  });

  final AppDependencies dependencies;

  /// Fixed locale (tests, screenshots); null follows the device.
  final Locale? locale;

  /// Replaces the app's delegates (tests: the pseudo-locales, D33).
  final List<LocalizationsDelegate<Object?>>? localizationsDelegates;

  @override
  Widget build(BuildContext context) => AppScope<AppDependencies>(
    dependencies: dependencies,
    child: SerenityShell(
      title: 'Breathe',
      appearance: dependencies.appearance,
      locale: locale,
      localizationsDelegates:
          localizationsDelegates ?? const [AppLocalizations.delegate],
      home: Routes.home(),
    ),
  );
}
