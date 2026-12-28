import 'package:breathe/app_dependencies.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/routing/routes.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';

/// The app's root: core's [SerenityShell] (Settings → Appearance, core's
/// strings, the Back label) with the app's strings in en, pt and es and
/// [AppDependencies] in an [AppScope]. Rename `BreatheApp` on first use.
class BreatheApp extends StatelessWidget {
  const BreatheApp({super.key, required this.dependencies, this.locale});

  final AppDependencies dependencies;

  /// Fixed locale (tests, screenshots); null follows the device.
  final Locale? locale;

  @override
  Widget build(BuildContext context) => AppScope<AppDependencies>(
    dependencies: dependencies,
    child: SerenityShell(
      title: 'Breathe',
      appearance: dependencies.appearance,
      locale: locale,
      localizationsDelegates: const [AppLocalizations.delegate],
      home: Routes.home(),
    ),
  );
}
