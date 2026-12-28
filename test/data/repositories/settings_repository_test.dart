import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

void main() {
  test('breathe.v1.settings contract', () async {
    await expectPrefKeyContract(
      settingsKey,
      appKey: 'breathe',
      samples: [
        const BreatheSettings(volume: 0, guide: GuideStyle.bar),
        const BreatheSettings(volume: 1, leadIn: false, keepScreenOn: false),
      ],
      corrupt: ['[1]', '{"v":2}', 'not json', 3],
    );
  });

  test('a field out of range takes its default; the rest are kept', () {
    final s = (settingsFromJson({
      'v': 1,
      'volume': 1.5,
      'leadIn': 'yes',
      'keepScreenOn': false,
      'guide': 'spiral',
    }) as Ok<BreatheSettings>).value;
    expect(s, const BreatheSettings(keepScreenOn: false));
    final missing = (settingsFromJson({'v': 1}) as Ok<BreatheSettings>).value;
    expect(missing, const BreatheSettings());
    final negative = (settingsFromJson({
      'v': 1,
      'volume': -0.1,
    }) as Ok<BreatheSettings>).value;
    expect(negative.volume, 0.6);
    final integer = (settingsFromJson({
      'v': 1,
      'volume': 1,
      'leadIn': false,
      'keepScreenOn': true,
      'guide': 'bar',
    }) as Ok<BreatheSettings>).value;
    expect(
      integer,
      const BreatheSettings(volume: 1, leadIn: false, guide: GuideStyle.bar),
    );
    expect(settingsToJson(const BreatheSettings()), {
      'v': 1,
      'volume': 0.6,
      'leadIn': true,
      'keepScreenOn': true,
      'guide': 'shape',
    });
  });

  test(
    'saves survive a new repository; a failed save stays for the session',
    () async {
      final stores = memoryKeyValueStores();
      final repo = PrefsSettingsRepository(
        Prefs(appKey: 'breathe', stores: stores),
      );
      expect(repo.settings.value, const BreatheSettings());
      await repo.save(const BreatheSettings(volume: 0.2));
      expect(
        PrefsSettingsRepository(
          Prefs(appKey: 'breathe', stores: stores),
        ).settings.value.volume,
        0.2,
      );
      (stores.backedUp as MemoryKeyValueStore).writeError = Exception('full');
      expect(
        await repo.save(const BreatheSettings(leadIn: false)),
        isA<Error<void>>(),
      );
      expect(repo.settings.value.leadIn, isFalse);
    },
  );
}
