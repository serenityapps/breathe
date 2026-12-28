import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/pattern_labels.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// The session screen, first cut: the pattern and its transport. BRE-6 adds
/// the breathing guide, the phase label and countdown, the end state and the
/// screen-reader announcements.
class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key, required this.session});

  final BreathSession session;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    return SerenityScaffold(
      title: l.patternName(session.plan.pattern),
      body: ValueListenableBuilder(
        valueListenable: session.status,
        builder: (context, status, _) => Center(
          child: TransportControls(
            state: switch (status) {
              SessionRunning() => TransportState.running,
              SessionPaused() => TransportState.paused,
              _ => TransportState.stopped,
            },
            labels: core.transportLabels,
            onPlay: session.resume,
            onPause: session.pause,
            onStop: () {
              session
                ..stop()
                ..close();
              Navigator.of(context).pop();
            },
          ),
        ),
      ),
    );
  }
}
