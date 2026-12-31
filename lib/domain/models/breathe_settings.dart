import 'package:flutter/foundation.dart' show immutable;

/// How the session shows the breath (breathe.md F5, Settings › Guide).
enum GuideStyle {
  /// The shape that grows and shrinks.
  shape,

  /// A static ring and a progress bar per phase; also what Reduce Motion
  /// forces in place of [shape].
  bar,

  /// The whole screen in [BreatheSettings.guideColor], brighter as you
  /// breathe in and darker as you breathe out (ADR 0005). Reduce Motion
  /// keeps it, with steady changes.
  color,
}

/// The app's own settings (breathe.md §6 Settings, F7, F3, F11).
@immutable
final class BreatheSettings {
  const BreatheSettings({
    this.volume = defaultVolume,
    this.leadIn = true,
    this.keepScreenOn = true,
    this.guide = GuideStyle.shape,
    this.guideColor = defaultGuideColor,
  });

  /// Sound cues on at 60 % (breathe.md Q2).
  static const defaultVolume = 0.6;

  /// Sound cue volume, 0 to 1; 0 turns the cues off (F7, F10).
  final double volume;

  /// The 3 s "Get ready" before the first breath (F3).
  final bool leadIn;

  /// Keep the screen on while a session runs (F11).
  final bool keepScreenOn;

  final GuideStyle guide;

  /// The colour of the [GuideStyle.color] guide, opaque `0xFFRRGGBB`.
  final int guideColor;

  /// serenity_ui's `SerenityPresetColors.ocean`, a calm mid-tone (tested to
  /// match; the domain stays free of the UI kit).
  static const defaultGuideColor = 0xFF2F6F9F;

  bool get soundOn => volume > 0;

  BreatheSettings copyWith({
    double? volume,
    bool? leadIn,
    bool? keepScreenOn,
    GuideStyle? guide,
    int? guideColor,
  }) => BreatheSettings(
    volume: volume ?? this.volume,
    leadIn: leadIn ?? this.leadIn,
    keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    guide: guide ?? this.guide,
    guideColor: guideColor ?? this.guideColor,
  );

  @override
  bool operator ==(Object other) =>
      other is BreatheSettings &&
      other.volume == volume &&
      other.leadIn == leadIn &&
      other.keepScreenOn == keepScreenOn &&
      other.guide == guide &&
      other.guideColor == guideColor;

  @override
  int get hashCode =>
      Object.hash(volume, leadIn, keepScreenOn, guide, guideColor);

  @override
  String toString() =>
      'BreatheSettings(volume $volume, leadIn $leadIn, '
      'keepScreenOn $keepScreenOn, ${guide.name}, '
      '#${guideColor.toRadixString(16)})';
}
