import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/breath_guide.dart';
import 'package:breathe/ui/core/color_guide.dart';
import 'package:breathe/ui/core/pattern_labels.dart';
import 'package:breathe/ui/session/view_models/session_view_model.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// The session screen (breathe.md §6 Session, F4–F6, F10, F12, F16, F17):
/// the guide, the phase label (a polite live region, once per phase), the
/// countdown, the cycle and the time left, the transport, and the end state
/// inline. Low-luminance by design: the theme's background and soft
/// surfaces, no pure white in dark. With Guide = Color the whole screen is
/// the guide ([ColorGuide]) and the text on it follows the fill.
class SessionScreen extends StatefulWidget {
  const SessionScreen({
    super.key,
    required this.viewModel,
    required this.clock,
  });

  final SessionViewModel viewModel;

  /// For the Stop toast's timer.
  final Clock clock;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late final AppLifecycleListener _lifecycle;

  SessionViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => _vm.visible = true,
      onHide: () => _vm.visible = false,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _stop() {
    _vm.stop();
    final l = AppLocalizations.of(context);
    SerenityToast.show(
      context,
      message: l.stoppedToast,
      announcement: l.stoppedToastAnnouncement,
      closeLabel: CoreLocalizations.of(context).close,
      actionLabel: l.undoButton,
      onAction: _vm.undoStop,
      clock: widget.clock,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final guide = _vm.settings.guide;
    // Reduce Motion turns the shape into the bar (F5) and keeps the colour,
    // with steady changes (ADR 0005).
    final mode = switch (guide) {
      GuideStyle.shape when !reduceMotion => BreathGuideMode.shape,
      GuideStyle.shape || GuideStyle.bar => BreathGuideMode.bar,
      GuideStyle.color => null,
    };
    final screen = SerenityScaffold(
      title: l.patternName(_vm.pattern),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: constraints.maxHeight * 0.42,
                child: _GuideArea(viewModel: _vm, mode: mode),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(SerenitySpacing.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PhaseLabel(viewModel: _vm),
                      const SizedBox(height: SerenitySpacing.s),
                      _Readouts(viewModel: _vm),
                      const SizedBox(height: SerenitySpacing.m),
                      _StatusLine(viewModel: _vm),
                      const SizedBox(height: SerenitySpacing.m),
                      if (_vm.ended)
                        _EndState(
                          viewModel: _vm,
                          onClose: () => Navigator.of(context).maybePop(),
                        )
                      else
                        TransportControls(
                          state: _vm.running
                              ? TransportState.running
                              : TransportState.paused,
                          labels: CoreLocalizations.of(context).transportLabels,
                          onPlay: _vm.resume,
                          onPause: _vm.pause,
                          onStop: _stop,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return PopScope<void>(
      // Back ends the session; there is nothing to come back to.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _vm.close();
      },
      child: mode != null
          ? screen
          : ListenableBuilder(
              listenable: _vm,
              builder: (context, child) => ColorGuide(
                segments: _vm.plan.segments,
                position: () => _vm.position,
                animating: _vm.running,
                color: Color(_vm.settings.guideColor),
                linear: reduceMotion,
                child: child!,
              ),
              child: screen,
            ),
    );
  }
}

/// The guide; a tap on it pauses a running session (F6). With the colour
/// guide ([mode] null) the area draws nothing: the whole screen is the
/// guide, and a tap here still pauses.
class _GuideArea extends StatelessWidget {
  const _GuideArea({required this.viewModel, required this.mode});

  final SessionViewModel viewModel;
  final BreathGuideMode? mode;

  @override
  Widget build(BuildContext context) {
    final running = viewModel.running;
    final mode = this.mode;
    final guide = mode == null
        ? const SizedBox.expand()
        : Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SerenitySpacing.xl,
              vertical: SerenitySpacing.m,
            ),
            child: BreathGuide(
              segments: viewModel.plan.segments,
              position: () => viewModel.position,
              animating: running,
              mode: mode,
              dimmed: viewModel.status is SessionPaused,
            ),
          );
    // One tree whether running or not, so the guide keeps its state (and
    // its ticker stops rather than being rebuilt) on pause.
    return Semantics(
      button: running,
      label: running ? CoreLocalizations.of(context).transportPause : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: running ? viewModel.pause : null,
        child: guide,
      ),
    );
  }
}

/// "Breathe in", large; a polite live region that changes once per phase
/// ("Breathe in, 4 seconds") and never per second (F16).
class _PhaseLabel extends StatelessWidget {
  const _PhaseLabel({required this.viewModel});

  final SessionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    final label = l.phaseLabel(viewModel.label);
    final ended = viewModel.ended;
    return Semantics(
      liveRegion: !ended,
      label: ended
          ? label
          : l.phaseAnnouncement(
              label,
              core.spokenDuration(viewModel.phaseDuration),
            ),
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 2,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: theme.typography.display.copyWith(
            color: ended
                ? theme.colors.onSurfaceMuted
                : theme.colors.onBackground,
          ),
        ),
      ),
    );
  }
}

/// The phase countdown (`TimerReadout`, read on focus, never live), the
/// cycle and the time left. Rebuilds once per whole second, from the
/// session's position on each frame while running.
class _Readouts extends StatefulWidget {
  const _Readouts({required this.viewModel});

  final SessionViewModel viewModel;

  @override
  State<_Readouts> createState() => _ReadoutsState();
}

class _ReadoutsState extends State<_Readouts>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _sample());
  late (Duration, Duration) _shown = _seconds();

  SessionViewModel get _vm => widget.viewModel;

  (Duration, Duration) _seconds() {
    final p = _vm.position;
    return (
      TimerReadout.wholeSeconds(p.remainingInSegment),
      TimerReadout.wholeSeconds(p.remainingTotal),
    );
  }

  void _sample() {
    final next = _seconds();
    if (next != _shown) setState(() => _shown = next);
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_Readouts old) {
    super.didUpdateWidget(old);
    _shown = _seconds();
    _sync();
  }

  void _sync() {
    if (_vm.running && !_ticker.isActive) {
      _ticker.start();
    } else if (!_vm.running && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_vm.ended) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    final (phaseLeft, totalLeft) = _shown;
    final phase = l.phaseLabel(_vm.label);
    final cycle = _vm.cycle;
    final muted = theme.typography.body.copyWith(
      color: theme.colors.onSurfaceMuted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TimerReadout(
          remaining: phaseLeft,
          size: ReadoutSize.small,
          spokenLabel: (left) => cycle == null
              ? l.countdownSpokenLeadIn(core.spokenDuration(left), phase)
              : l.countdownSpoken(
                  core.spokenDuration(left),
                  phase,
                  cycle,
                  _vm.cycles,
                ),
        ),
        const SizedBox(height: SerenitySpacing.s),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: SerenitySpacing.m,
          children: [
            if (cycle != null) Text(l.cycleOf(cycle, _vm.cycles), style: muted),
            Semantics(
              label: core.spokenTimeLeft(totalLeft),
              excludeSemantics: true,
              child: Text(
                l.timeLeftShort(TimerReadout.format(totalLeft)),
                style: muted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Paused (and why), or the sounds-off or sound-unavailable note (F10).
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.viewModel});

  final SessionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    final text = switch (viewModel.status) {
      SessionPaused(reason: PauseReason.user) => l.pausedLabel,
      SessionPaused(reason: PauseReason.restored) => l.pausedRestored,
      SessionPaused(reason: PauseReason.interrupted) => l.pausedInterrupted,
      SessionPaused(reason: PauseReason.noisy) => l.pausedNoisy,
      SessionRunning() when !viewModel.soundOn => l.soundsOffNotice,
      SessionRunning() when viewModel.soundUnavailable =>
        l.soundUnavailableNotice,
      SessionRunning()
          when viewModel.backgroundUnavailable &&
              !viewModel.settings.keepScreenOn =>
        l.backgroundUnavailableNotice,
      _ => null,
    };
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      textAlign: TextAlign.center,
      style: theme.typography.body.copyWith(color: theme.colors.onSurface),
    );
  }
}

/// The end state inline (F12): "Done · 3:56 · 15 cycles" or "Stopped ·
/// 1:10", Again (primary) and Close. No score, no streak.
class _EndState extends StatelessWidget {
  const _EndState({required this.viewModel, required this.onClose});

  final SessionViewModel viewModel;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    final breathed = TimerReadout.format(
      viewModel.breathedAt(viewModel.position),
    );
    final summary = viewModel.status is SessionFinished
        ? l.doneSummary(breathed, l.cyclesValue(viewModel.cycles))
        : l.stoppedSummary(breathed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          summary,
          textAlign: TextAlign.center,
          style: theme.typography.title.copyWith(
            color: theme.colors.onBackground,
          ),
        ),
        const SizedBox(height: SerenitySpacing.l),
        SerenityButton(label: l.againButton, onPressed: viewModel.again),
        const SizedBox(height: SerenitySpacing.s),
        SerenityButton(
          label: core.close,
          variant: SerenityButtonVariant.secondary,
          onPressed: onClose,
        ),
      ],
    );
  }
}
