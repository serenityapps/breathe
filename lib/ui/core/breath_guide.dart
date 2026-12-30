import 'dart:math' as math;

import 'package:breathe/ui/core/breath_level.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_time/serenity_time.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// How the guide draws.
enum BreathGuideMode {
  /// The shape that grows and shrinks (F4).
  shape,

  /// A static ring and a bar filling once per phase: Reduce Motion, or
  /// Settings › Guide = Bar (F5).
  bar,
}

/// The breathing guide (breathe.md F4, F5; a single-app visual, ARC-19).
///
/// While [animating], a vsync [Ticker] samples [position] every frame and
/// repaints; the clock stays the only time source (the guide never counts
/// time itself). One `CustomPainter` in a `RepaintBoundary`, no blur or
/// shader (R5). Decorative for screen readers: the label and countdown
/// carry the meaning (F16).
class BreathGuide extends StatefulWidget {
  const BreathGuide({
    super.key,
    required this.segments,
    required this.position,
    required this.animating,
    this.mode = BreathGuideMode.shape,
    this.dimmed = false,
  });

  final List<Segment> segments;

  /// Where the session is; called once per frame while [animating].
  final ClockPosition Function() position;

  /// Whether the clock moves (running); otherwise one still frame.
  final bool animating;
  final BreathGuideMode mode;

  /// Paused: drawn in muted colours.
  final bool dimmed;

  /// The smallest shape, as a share of the largest.
  static const minShare = 0.45;

  @override
  State<BreathGuide> createState() => _BreathGuideState();
}

class _BreathGuideState extends State<BreathGuide>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _sample());
  late final ValueNotifier<ClockPosition> _position = ValueNotifier(
    widget.position(),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(BreathGuide old) {
    super.didUpdateWidget(old);
    _sample();
    _sync();
  }

  void _sample() => _position.value = widget.position();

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
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SerenityTheme.of(context).colors;
    final painter = switch (widget.mode) {
      BreathGuideMode.shape => _ShapePainter(
        repaint: _position,
        segments: widget.segments,
        fill: (widget.dimmed ? c.onSurfaceMuted : c.primary).withValues(
          alpha: 0.2,
        ),
        outline: widget.dimmed ? c.onSurfaceMuted : c.primary,
        track: c.gaugeTrack,
      ),
      BreathGuideMode.bar => _BarPainter(
        repaint: _position,
        segments: widget.segments,
        rtl: Directionality.of(context) == TextDirection.rtl,
        ring: widget.dimmed ? c.onSurfaceMuted : c.primary,
        track: c.gaugeTrack,
        fill: widget.dimmed ? c.onSurfaceMuted : c.gaugeNeedle,
      ),
    };
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(painter: painter, child: const SizedBox.expand()),
      ),
    );
  }
}

/// A circle between [BreathGuide.minShare] and the full size, filled and
/// outlined, inside a track ring at the full size.
class _ShapePainter extends CustomPainter {
  _ShapePainter({
    required this.repaint,
    required this.segments,
    required this.fill,
    required this.outline,
    required this.track,
  }) : super(repaint: repaint);

  final ValueListenable<ClockPosition> repaint;
  final List<Segment> segments;
  final Color fill;
  final Color outline;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final max = math.min(size.width, size.height) / 2 - SerenityStroke.bold;
    if (max <= 0) return;
    final level = BreathLevel.at(segments, repaint.value);
    final share = BreathGuide.minShare + (1 - BreathGuide.minShare) * level;
    final radius = max * share;
    canvas
      ..drawCircle(
        center,
        max,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = SerenityStroke.regular
          ..color = track,
      )
      ..drawCircle(center, radius, Paint()..color = fill)
      ..drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = SerenityStroke.bold
          ..color = outline,
      );
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.fill != fill || old.outline != outline || old.track != track;
}

/// A static ring and, under it, a bar that fills once per phase (F5), from
/// the start side (the right in right-to-left languages).
class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.repaint,
    required this.segments,
    required this.rtl,
    required this.ring,
    required this.track,
    required this.fill,
  }) : super(repaint: repaint);

  final ValueListenable<ClockPosition> repaint;
  final List<Segment> segments;
  final bool rtl;
  final Color ring;
  final Color track;
  final Color fill;

  static const double barHeight = SerenityStroke.bold * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final ringSpace = size.height - barHeight - SerenitySpacing.l;
    final radius =
        math.min(size.width, ringSpace) / 2 * 0.8 - SerenityStroke.bold;
    if (radius > 0) {
      canvas.drawCircle(
        Offset(size.width / 2, ringSpace / 2),
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = SerenityStroke.bold
          ..color = ring,
      );
    }
    final top = size.height - barHeight;
    final bar = RRect.fromLTRBR(
      0,
      top,
      size.width,
      size.height,
      const Radius.circular(barHeight / 2),
    );
    canvas.drawRRect(bar, Paint()..color = track);
    final progress = BreathLevel.progress(segments, repaint.value);
    if (progress > 0) {
      final width = size.width * progress;
      canvas.drawRRect(
        RRect.fromLTRBR(
          rtl ? size.width - width : 0,
          top,
          rtl ? size.width : width,
          size.height,
          const Radius.circular(barHeight / 2),
        ),
        Paint()..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.rtl != rtl ||
      old.ring != ring ||
      old.track != track ||
      old.fill != fill;
}
