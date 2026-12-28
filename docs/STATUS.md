# Status

Last update: 2026-12-28

Spec: `specs/breathe.md` (roadmap). Kit: `71d5731` (kit main on 2026-12-28: `SegmentClock`/`ClockSnapshot`, W5
`TimerReadout`, `TransportControls`, `Stepper`, `VolumeSlider`). The GitHub repo `serenityapps/breathe` doesn't
exist yet; this code was built in a local repo and is pushed when the maintainer creates the repo.

## Done
- BRE-1 scaffold: app-template (`0f3a45e`) copied and renamed by hand (`serenity_tool new-app`, PLT-14c, isn't
  built yet): package `breathe`, app id `org.serenityapps.breathe`, names Breathe / Respirar / Respirar (ARB,
  Android `strings.xml`, iOS `InfoPlist.strings`); every `serenity_*` at kit `71d5731`; `serenity_time` and
  `serenity_billing` added; `main.dart` sells the supporter purchase (`InAppPurchaseSupporterStore`,
  `org.serenityapps.breathe.supporter`); `serenity.yaml` per breathe.md §8.4 except audio (below);
  `serenity_tool sync`, `store` (Play listing drafts from breathe.md §10), `check` and `policy` pass with the
  kit's tool at `71d5731`. The template's sample counter stays until BRE-5 replaces Home.

## Pending or blocked
- **Audio (BRE-3 audio part, BRE-7):** `serenity_audio` (`CueScheduler`, `AudibleSession`, PLT-31a/b) is in open kit
  PRs #40, #43, #44, not on kit main. So `serenity.yaml` has `capabilities: [time]` and `audio.background: false`
  (no media-playback service, no `AudioServiceActivity`); both change with the kit bump that brings serenity_audio.
- **Size budget:** `size_budget_kb` is units' value (17,570) until the first CI `build-android` run measures
  breathe's own APK (no Android SDK where this was scaffolded).
- **CI:** not run yet (no GitHub repo). `kit/apps.yaml` lists only units; adding `{repo: breathe, state: building}`
  is a kit PR for later.

## Next
- BRE-2 domain models, presets and `SessionPlanner`.
