import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_ui/serenity_ui.dart';

void main() {
  test(
    'defaults: cues at 60 %, lead-in on, screen on, shape (Q2, F3, F11)',
    () {
      const s = BreatheSettings();
      expect(s.volume, 0.6);
      expect(s.soundOn, isTrue);
      expect(s.leadIn, isTrue);
      expect(s.keepScreenOn, isTrue);
      expect(s.guide, GuideStyle.shape);
      expect(s.copyWith(volume: 0).soundOn, isFalse);
      // The colour guide starts on Ocean, a calm preset.
      expect(
        s.guideColor,
        SerenityPresetColors.ocean.toARGB32(),
      );
    },
  );

  test('copyWith and equality', () {
    const s = BreatheSettings();
    final changed = s.copyWith(
      volume: 0.3,
      leadIn: false,
      keepScreenOn: false,
      guide: GuideStyle.color,
      guideColor: 0xFFC97B94,
    );
    expect(
      changed,
      const BreatheSettings(
        volume: 0.3,
        leadIn: false,
        keepScreenOn: false,
        guide: GuideStyle.color,
        guideColor: 0xFFC97B94,
      ),
    );
    expect(changed, isNot(changed.copyWith(guideColor: 0xFF000000)));
    expect(s.copyWith(), s);
    expect(s.hashCode, const BreatheSettings().hashCode);
    expect(changed, isNot(s));
    expect(
      s.toString(),
      'BreatheSettings(volume 0.6, leadIn true, keepScreenOn true, shape, '
      '#ff2f6f9f)',
    );
  });
}
