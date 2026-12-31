import 'package:breathe/ui/core/breath_level.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_time/serenity_time.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// The colours of the colour guide (ADR 0005), pure so tests can check
/// every preset at every level.
///
/// The fill keeps the chosen colour's hue and HSL saturation and moves its
/// HSL lightness between a dark and a bright end: [lightSchemeDark] to
/// [lightSchemeBright] (20 % to 70 %) in the light schemes and
/// [darkSchemeDark] to [darkSchemeBright] (12 % to 55 %) in the dark ones,
/// which stay low-luminance (breathe.md §6 Session). Both ends keep the hue,
/// so the colour is recognisable all through the breath; the chosen colour
/// itself (a mid-tone preset sits near 40 % to 60 %) shows partway. Text
/// on it is black or white, whichever contrasts more ([foreground]), which
/// is at least 4.5:1 on any opaque colour.
abstract final class GuideTint {
  /// HSL lightness at level 0 (breath out) and 1 (breath in), light schemes.
  static const lightSchemeDark = 0.20;
  static const lightSchemeBright = 0.70;

  /// The same in the dark schemes.
  static const darkSchemeDark = 0.12;
  static const darkSchemeBright = 0.55;

  /// The fill for [color] at [level] (0 to 1, from [BreathLevel]).
  static Color fill(Color color, double level, {required bool dark}) {
    final hsl = HSLColor.fromColor(color.withValues(alpha: 1));
    final (low, high) = dark
        ? (darkSchemeDark, darkSchemeBright)
        : (lightSchemeDark, lightSchemeBright);
    final l = low + (high - low) * level.clamp(0.0, 1.0);
    return hsl.withLightness(l).toColor();
  }

  /// Text and icons on [fill]: black or white, whichever contrasts more.
  static Color foreground(Color fill) => SerenityPresetColors.contentOn(fill);

  /// WCAG contrast ratio of two opaque colours, 1 to 21.
  static double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final (hi, lo) = la > lb ? (la, lb) : (lb, la);
    return (hi + 0.05) / (lo + 0.05);
  }

  /// [base] with every role the session screen draws with set from [fg] on
  /// a fill that the [ColorGuide] paints behind it: backgrounds and
  /// surfaces clear, text, outlines, focus and the filled button in [fg],
  /// what sits on that button in the other of black and white. Typography
  /// and the roles the screen doesn't use stay [base]'s.
  static SerenityThemeData theme(SerenityThemeData base, Color fg) {
    final c = base.colors;
    const clear = Color(0x00000000);
    final on = fg.computeLuminance() > 0.5
        ? const Color(0xFF000000)
        : const Color(0xFFFFFFFF);
    return SerenityThemeData(
      typography: base.typography,
      colors: SerenityColors(
        background: clear,
        surface: clear,
        surfaceVariant: fg.withValues(alpha: 0.16),
        onBackground: fg,
        onSurface: fg,
        onSurfaceMuted: fg,
        primary: fg,
        onPrimary: on,
        outline: fg,
        focus: fg,
        danger: fg,
        success: fg,
        warning: fg,
        scrim: c.scrim,
        gaugeTrack: fg.withValues(alpha: 0.32),
        gaugeNeedle: fg,
        chartSeries1: c.chartSeries1,
        chartSeries2: c.chartSeries2,
        chartSeries3: c.chartSeries3,
        chartSeries4: c.chartSeries4,
      ),
    );
  }
}

/// The colour guide (Settings › Guide = Color): [child] (the whole session
/// screen) over a fill of [color] that brightens as you breathe in, rests
/// while you hold and darkens as you breathe out ([GuideTint]).
///
/// While [animating], a vsync [Ticker] samples [position] every frame and
/// repaints the fill alone; the clock stays the only time source. The
/// level eases like the shape's, or changes at a steady rate when [linear]
/// (Reduce Motion, ADR 0005). A phase lasts at least 1 s, so the fill
/// swings at most once a second. [child]'s theme switches between black
/// and white text only when the fill crosses the midpoint, so the screen
/// rebuilds at most twice a cycle. Decorative: the phase label speaks.
class ColorGuide extends StatefulWidget {
  const ColorGuide({
    super.key,
    required this.segments,
    required this.position,
    required this.animating,
    required this.color,
    required this.child,
    this.linear = false,
  });

  final List<Segment> segments;

  /// Where the session is; called once per frame while [animating].
  final ClockPosition Function() position;

  /// Whether the clock moves (running); otherwise one still frame.
  final bool animating;

  /// The chosen colour (opaque).
  final Color color;

  /// Steady changes instead of easing (Reduce Motion).
  final bool linear;
  final Widget child;

  @override
  State<ColorGuide> createState() => _ColorGuideState();
}

class _ColorGuideState extends State<ColorGuide>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _sample());
  late final ValueNotifier<double> _level = ValueNotifier(_levelNow());

  double _levelNow() => BreathLevel.at(
    widget.segments,
    widget.position(),
    linear: widget.linear,
  );

  void _sample() => _level.value = _levelNow();

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ColorGuide old) {
    super.didUpdateWidget(old);
    _sample();
    _sync();
  }

  void _sync() {
    if (widget.animating && !_ticker.isActive) {
      _ticker.start();
    } else if (!widget.animating && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = SerenityTheme.of(context);
    final dark = base.colors.background.computeLuminance() < 0.5;
    return CustomPaint(
      painter: ColorGuideFill(
        repaint: _level,
        color: widget.color,
        dark: dark,
      ),
      child: _ForegroundTheme(
        level: _level,
        color: widget.color,
        dark: dark,
        base: base,
        child: RepaintBoundary(child: widget.child),
      ),
    );
  }
}

/// [child] under [GuideTint.theme] for the fill at [level]; rebuilds only
/// when the foreground flips.
class _ForegroundTheme extends StatefulWidget {
  const _ForegroundTheme({
    required this.level,
    required this.color,
    required this.dark,
    required this.base,
    required this.child,
  });

  final ValueListenable<double> level;
  final Color color;
  final bool dark;
  final SerenityThemeData base;
  final Widget child;

  @override
  State<_ForegroundTheme> createState() => _ForegroundThemeState();
}

class _ForegroundThemeState extends State<_ForegroundTheme> {
  late Color _fg = _foreground();

  Color _foreground() => GuideTint.foreground(
    GuideTint.fill(widget.color, widget.level.value, dark: widget.dark),
  );

  void _onLevel() {
    final next = _foreground();
    if (next != _fg) setState(() => _fg = next);
  }

  @override
  void initState() {
    super.initState();
    widget.level.addListener(_onLevel);
  }

  @override
  void dispose() {
    widget.level.removeListener(_onLevel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _fg = _foreground();
    return SerenityTheme(
      data: GuideTint.theme(widget.base, _fg),
      child: widget.child,
    );
  }
}

/// The whole area in [GuideTint.fill] at the current level ([fill]).
class ColorGuideFill extends CustomPainter {
  ColorGuideFill({
    required this.repaint,
    required this.color,
    required this.dark,
  }) : super(repaint: repaint);

  final ValueListenable<double> repaint;
  final Color color;
  final bool dark;

  /// The colour painted now.
  Color get fill => GuideTint.fill(color, repaint.value, dark: dark);

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, Paint()..color = fill);

  @override
  bool shouldRepaint(ColorGuideFill old) =>
      old.color != color || old.dark != dark;
}
