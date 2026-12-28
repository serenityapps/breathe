import 'dart:async';

import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/pattern_labels.dart';
import 'package:breathe/ui/editor/view_models/editor_view_model.dart';
import 'package:breathe/ui/editor/widgets/pattern_editor_sheet.dart';
import 'package:breathe/ui/home/view_models/home_view_model.dart';
import 'package:breathe/ui/home/widgets/custom_list_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// Home (breathe.md §6): preset chips, the selected pattern's card, its
/// length, what Start runs, and Start; the supporter slot below Start.
/// Box at 4 minutes is ready on first launch (D01), one tap from a session
/// (D02).
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.viewModel,
    required this.onOpenSettings,
    required this.onOpenSession,
    this.supportSlot = const SizedBox.shrink(),
  });

  final HomeViewModel viewModel;
  final VoidCallback onOpenSettings;

  /// Shows a session on its own screen; completes when it is closed.
  final Future<void> Function(BreathSession session) onOpenSession;

  /// Core's `SupportPromptSlot`, wired to `HomeViewModel.idle`.
  final Widget supportSlot;

  /// The widest the content gets on tablets (D40).
  static const maxContentWidth = 600.0;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    // A session the app was killed in comes back on top of Home (F14).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final restored = _vm.restoreSaved();
      if (restored != null) unawaited(_open(restored));
    });
  }

  Future<void> _open(BreathSession session) async {
    _vm.covered = true;
    await widget.onOpenSession(session);
    if (mounted) _vm.covered = false;
  }

  Future<void> _cover(Future<void> Function() sheet) async {
    _vm.covered = true;
    await sheet();
    if (mounted) _vm.covered = false;
  }

  Future<void> _openCustom() => _cover(() async {
    if (_vm.custom.isEmpty) return _newPattern();
    final picked = await showCustomList(context, _vm);
    if (!mounted) return;
    switch (picked) {
      case CustomPick(:final pattern):
        _vm.select(pattern);
      case NewPatternPick():
        await _newPattern();
      case null:
        break;
    }
  });

  Future<void> _newPattern() async {
    final pattern = await showPatternEditor(
      context,
      EditorViewModel(id: _vm.newId()),
    );
    if (pattern != null && mounted) await _vm.saveCustom.execute(pattern);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Listener(
      // Any tap counts as activity for the idle moment.
      onPointerDown: (_) => _vm.touched(),
      child: SerenityScaffold(
        title: l.appTitle,
        actions: [SettingsButton(onPressed: widget.onOpenSettings)],
        body: ListenableBuilder(
          listenable: Listenable.merge([_vm, _vm.saveCustom]),
          builder: (context, _) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: HomeScreen.maxContentWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.all(SerenitySpacing.m),
                children: [
                  _Chips(viewModel: _vm, onCustom: _openCustom),
                  const SizedBox(height: SerenitySpacing.l),
                  _PatternCard(pattern: _vm.pattern),
                  const SizedBox(height: SerenitySpacing.l),
                  _LengthControl(viewModel: _vm),
                  const SizedBox(height: SerenitySpacing.l),
                  SerenityButton(
                    label: l.startButton,
                    onPressed: () => _open(_vm.start()),
                  ),
                  if (_vm.saveCustom.error) ...[
                    const SizedBox(height: SerenitySpacing.m),
                    ErrorState(cause: l.customSaveFailed, nextStep: l.tryAgain),
                  ],
                  const SizedBox(height: SerenitySpacing.l),
                  widget.supportSlot,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The preset chips and Custom, wrapping (PLATFORM §5 choices rule).
class _Chips extends StatelessWidget {
  const _Chips({required this.viewModel, required this.onCustom});

  final HomeViewModel viewModel;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final selected = viewModel.pattern;
    return Wrap(
      spacing: SerenitySpacing.s,
      runSpacing: SerenitySpacing.s,
      children: [
        for (final p in viewModel.presets)
          SerenityChip(
            label: l.presetChip(p.preset!),
            selected: p == selected,
            onTap: () => viewModel.select(p),
          ),
        SerenityChip(
          label: l.presetCustom,
          selected: !selected.isPreset,
          onTap: onCustom,
        ),
      ],
    );
  }
}

/// The selected pattern: name, phase text, breaths per minute.
class _PatternCard extends StatelessWidget {
  const _PatternCard({required this.pattern});

  final BreathPattern pattern;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    final c = theme.colors;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(SerenityRadius.m),
          border: Border.all(color: c.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(SerenitySpacing.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.patternName(pattern),
                style: theme.typography.title.copyWith(color: c.onSurface),
              ),
              const SizedBox(height: SerenitySpacing.s),
              Text(
                l.phaseText(pattern),
                style: theme.typography.body.copyWith(color: c.onSurface),
              ),
              const SizedBox(height: SerenitySpacing.xs),
              Text(
                l.breathsPerMinuteOf(pattern),
                style: theme.typography.caption.copyWith(
                  color: c.onSurfaceMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Minutes · Cycles, the stepper and what Start runs (F2).
class _LengthControl extends StatelessWidget {
  const _LengthControl({required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    final length = viewModel.length;
    final plan = viewModel.plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedControl<LengthMode>(
          semanticLabel: l.lengthModeLabel,
          options: [
            SegmentOption(LengthMode.minutes, l.lengthMinutes),
            SegmentOption(LengthMode.cycles, l.lengthCycles),
          ],
          value: length.mode,
          onChanged: viewModel.setMode,
        ),
        const SizedBox(height: SerenitySpacing.s),
        Stepper(
          label: l.lengthLabel,
          value: length.value,
          min: viewModel.minValue,
          max: viewModel.maxValue,
          onChanged: viewModel.setValue,
          valueText: (v) => l.lengthValue(length.mode, v),
          spokenValue: (v) => length.mode == LengthMode.minutes
              ? core.durationMinutes(v)
              : l.cyclesValue(v),
          decreaseLabel: core.stepperDecrease(l.lengthLabel),
          increaseLabel: core.stepperIncrease(l.lengthLabel),
        ),
        const SizedBox(height: SerenitySpacing.s),
        Semantics(
          label: l.planSummarySpokenOf(plan, core),
          excludeSemantics: true,
          child: Text(
            l.planSummaryOf(plan),
            textAlign: TextAlign.center,
            style: theme.typography.body.copyWith(
              color: theme.colors.onSurfaceMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
