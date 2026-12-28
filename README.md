# Breathe

A calm breathing timer: box breathing (4 in, 4 hold, 4 out, 4 hold) in one tap, plus 4-7-8, resonant breathing, the
double-inhale sigh and your own patterns. A shape grows and shrinks with your breath, soft sounds and a light
vibration mark each phase. No streaks, no reminders, no account. Portuguese and Spanish name: **Respirar**.

Part of [serenityapps](https://github.com/serenityapps):

> Utility apps that just work. Free, open source (Apache 2.0), no ads,
> no tracking and no account.

Breathe is a timer, not medical advice. If you feel dizzy or short of breath, stop and breathe normally.

## Build and test
Flutter 3.50.4 (`environment.flutter` in `pubspec.yaml`), then:

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test                 # unit, widget and golden tests (goldens: Linux at the pinned Flutter)
dart run serenity_tool check
dart run serenity_tool policy
```

The kit ([serenityapps/kit](https://github.com/serenityapps/kit)) is pinned by one SHA on every `serenity_*`
dependency. Move to a newer kit with `dart run serenity_tool sync --kit <sha of kit main>`, then `flutter pub get`.

## Docs
- `docs/PRODUCT.md`: what the app is and is not; the full spec is `specs/breathe.md` in serenityapps/roadmap.
- `docs/STATUS.md`: what is done and what is next.
- `docs/plans/`: the plan items BRE-1…BRE-16.
- `docs/decisions/`: architecture decisions.

## License
Apache License 2.0. See [LICENSE](LICENSE).
