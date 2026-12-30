import 'package:flutter/foundation.dart' show immutable;

/// How the session shows the breath (breathe.md F5, Settings › Guide).
enum GuideStyle {
  /// The shape that grows and shrinks.
  shape,

  /// A static ring and a progress bar per phase; also what Reduce Motion
  /// forces.
  bar,
}

/// The app's own settings (breathe.md §6 Settings, F7, F3, F11).
@immutable
final class BreatheSettings {
  const BreatheSettings({
    this.volume = defaultVolume,
    this.leadIn = true,
    this.keepScreenOn = true,
    this.guide = GuideStyle.shape,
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

  bool get soundOn => volume > 0;

  BreatheSettings copyWith({
    double? volume,
    bool? leadIn,
    bool? keepScreenOn,
    GuideStyle? guide,
  }) => BreatheSettings(
    volume: volume ?? this.volume,
    leadIn: leadIn ?? this.leadIn,
    keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    guide: guide ?? this.guide,
  );

  @override
  bool operator ==(Object other) =>
      other is BreatheSettings &&
      other.volume == volume &&
      other.leadIn == leadIn &&
      other.keepScreenOn == keepScreenOn &&
      other.guide == guide;

  @override
  int get hashCode => Object.hash(volume, leadIn, keepScreenOn, guide);

  @override
  String toString() =>
      'BreatheSettings(volume $volume, leadIn $leadIn, '
      'keepScreenOn $keepScreenOn, ${guide.name})';
}
