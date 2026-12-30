import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:serenity_core/serenity_core.dart';

/// The app's own settings (breathe.md §6). A failed write is returned and
/// the change stays for this session.
abstract interface class SettingsRepository {
  ValueListenable<BreatheSettings> get settings;

  Future<Result<void>> save(BreatheSettings settings);
}

/// `{"v":1,"volume":0.6,"leadIn":true,"keepScreenOn":true,"guide":"shape"}`.
/// A field that is missing or out of range takes its default; anything but
/// a version 1 object is an error ([Prefs] then reads the defaults).
Result<BreatheSettings> settingsFromJson(Object? json) {
  if (json is! Map<String, Object?> || json['v'] != 1) {
    return const Result.error(FormatException('settings: not version 1'));
  }
  const d = BreatheSettings();
  final volume = json['volume'];
  final leadIn = json['leadIn'];
  final keepScreenOn = json['keepScreenOn'];
  final guide = GuideStyle.values
      .where((g) => g.name == json['guide'])
      .firstOrNull;
  final fixed = <String>[
    if (volume is! num || volume < 0 || volume > 1) 'volume',
    if (leadIn is! bool) 'leadIn',
    if (keepScreenOn is! bool) 'keepScreenOn',
    if (guide == null) 'guide',
  ];
  if (fixed.isNotEmpty) {
    Log.warn('Settings ${fixed.join(', ')} out of range; using defaults');
  }
  return Result.ok(
    BreatheSettings(
      volume: volume is num && volume >= 0 && volume <= 1
          ? volume.toDouble()
          : d.volume,
      leadIn: leadIn is bool ? leadIn : d.leadIn,
      keepScreenOn: keepScreenOn is bool ? keepScreenOn : d.keepScreenOn,
      guide: guide ?? d.guide,
    ),
  );
}

Object? settingsToJson(BreatheSettings s) => {
  'v': 1,
  'volume': s.volume,
  'leadIn': s.leadIn,
  'keepScreenOn': s.keepScreenOn,
  'guide': s.guide.name,
};

/// `breathe.v1.settings`, backed up.
const settingsKey = PrefKey<BreatheSettings>(
  'settings',
  version: 1,
  fallback: BreatheSettings(),
  codec: JsonPrefCodec(fromJson: settingsFromJson, toJson: settingsToJson),
);

/// [SettingsRepository] on backed-up [Prefs].
class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs)
    : _settings = ValueNotifier(_prefs.read(settingsKey));

  final Prefs _prefs;
  final ValueNotifier<BreatheSettings> _settings;

  @override
  ValueListenable<BreatheSettings> get settings => _settings;

  @override
  Future<Result<void>> save(BreatheSettings settings) {
    _settings.value = settings;
    return _prefs.write(settingsKey, settings);
  }
}
