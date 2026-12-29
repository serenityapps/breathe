import 'dart:async';

import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/ui/core/localized_media_texts.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_billing/serenity_billing.dart';
import 'package:serenity_core/serenity_core.dart';

/// Composition root only (ENGINEERING §3): opens storage, builds
/// [AppDependencies] with the Google Play / App Store supporter purchase
/// (`org.serenityapps.breathe.supporter`, one optional non-consumable that
/// unlocks nothing; breathe.md §1) and the lock screen's words in the
/// device's language, starts usage tracking and runs the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  const clock = SystemClock();
  final stores = await KeyValueStoreOpener(now: clock.now).open();
  switch (stores) {
    case Ok(:final value):
      final dependencies = AppDependencies.create(
        prefs: Prefs(appKey: appKey, stores: value),
        clock: clock,
        store: InAppPurchaseSupporterStore(appId: appId),
        strings: appLocalizationsFor(
          WidgetsBinding.instance.platformDispatcher.locales,
        ),
      );
      unawaited(dependencies.usage.start());
      runApp(BreatheApp(dependencies: dependencies));
    case Error(:final error, :final stackTrace):
      Log.error('Preferences could not be opened', error, stackTrace);
  }
}
