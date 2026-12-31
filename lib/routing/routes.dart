import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/home/view_models/home_view_model.dart';
import 'package:breathe/ui/home/widgets/home_screen.dart';
import 'package:breathe/ui/session/view_models/session_view_model.dart';
import 'package:breathe/ui/session/widgets/session_screen.dart';
import 'package:breathe/ui/settings/view_models/session_settings_view_model.dart';
import 'package:breathe/ui/settings/view_models/sound_cues_view_model.dart';
import 'package:breathe/ui/settings/widgets/help_tips.dart';
import 'package:breathe/ui/settings/widgets/session_settings_rows.dart';
import 'package:breathe/ui/settings/widgets/sound_cues_row.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// Typed route factories (Navigator 1.0, ENGINEERING §8). Each builds its
/// screen's view model from [AppDependencies]; [ViewModelHost] disposes it
/// with the route.
abstract final class Routes {
  /// Home, the app's first page (one content screen and Settings; no
  /// navigation bar).
  static Widget home() => ViewModelHost<HomeViewModel>(
    create: (context) {
      final d = AppScope.of<AppDependencies>(context);
      return HomeViewModel(
        patterns: d.patterns,
        settings: d.settings,
        sessions: d.sessions,
        ids: d.ids,
        clock: d.clock,
      );
    },
    builder: (context, viewModel) {
      final d = AppScope.of<AppDependencies>(context);
      final l = AppLocalizations.of(context);
      final appName = l.appTitle;
      return HomeScreen(
        viewModel: viewModel,
        onOpenSettings: () => Navigator.of(context).push(settings(d, l)),
        onOpenSession: (s) => Navigator.of(context).push(session(s)),
        supportSlot: SupportPromptSlot(
          policy: d.supportPolicy,
          supporter: d.supporter,
          isIdle: viewModel.idle,
          about: d.about(appName),
          launcher: d.launcher,
        ),
      );
    },
  );

  /// The session screen over [s]; the session is disposed with its route.
  static Route<void> session(BreathSession s) => SerenityPageRoute<void>(
    builder: (context) => _Disposing(
      session: s,
      child: ViewModelHost<SessionViewModel>(
        create: (_) => SessionViewModel(s),
        builder: (context, viewModel) => SessionScreen(
          viewModel: viewModel,
          clock: AppScope.of<AppDependencies>(context).clock,
        ),
      ),
    ),
  );

  /// Core's Settings screen (breathe.md §6 Settings) with the app's Session
  /// section: Sound cues, Guide, Guide color (only with Guide = Color),
  /// Lead-in, Keep screen on; core adds Appearance, Haptics, Support and
  /// rate, Help and about (9 rows at most, D15), and Help and tips gets the
  /// app's [helpTips] (F18).
  static Route<void> settings(AppDependencies d, AppLocalizations l) =>
      SettingsScreen.route(
        services: d.shell(l.appTitle, tips: helpTips(l)),
        appSections: [
          SettingsSection(
            title: l.settingsSessionSection,
            rows: [
              ViewModelHost<SoundCuesViewModel>(
                create: (_) =>
                    SoundCuesViewModel(settings: d.settings, cues: d.cues),
                builder: (_, viewModel) => SoundCuesRow(viewModel: viewModel),
              ),
              _sessionRow(d, (vm) => GuideRow(viewModel: vm)),
              _sessionRow(d, (vm) => GuideColorRow(viewModel: vm)),
              _sessionRow(d, (vm) => LeadInRow(viewModel: vm)),
              _sessionRow(d, (vm) => KeepScreenOnRow(viewModel: vm)),
            ],
          ),
        ],
      );

  /// One Session row over its own [SessionSettingsViewModel] (each row is
  /// disposed with the screen).
  static Widget _sessionRow(
    AppDependencies d,
    Widget Function(SessionSettingsViewModel viewModel) row,
  ) => ViewModelHost<SessionSettingsViewModel>(
    create: (_) => SessionSettingsViewModel(settings: d.settings),
    builder: (_, viewModel) => row(viewModel),
  );
}

/// Disposes [session] with the route that shows it.
class _Disposing extends StatefulWidget {
  const _Disposing({required this.session, required this.child});

  final BreathSession session;
  final Widget child;

  @override
  State<_Disposing> createState() => _DisposingState();
}

class _DisposingState extends State<_Disposing> {
  @override
  void dispose() {
    widget.session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
