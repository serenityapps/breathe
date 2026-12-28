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
- BRE-2 domain (F1–F3): `BreathPattern` / `BreathStep` (whole milliseconds; kinds inhale, topUp, holdFull, exhale,
  holdEmpty), `Presets` (Box 4-4-4-4 at 4 min, 4-7-8 at 4 cycles, Resonant 5.5-5.5 at 5 min, Sigh 2+1-6 at 5 min),
  `SessionLength` (minutes 1–60 rounding half up to whole cycles, at least 1; cycles 1–200; 2 h timeline cap) and
  `SessionPlanner` (drops 0 s steps, no trailing hold after the last exhale, optional 3 s lead-in; segments tagged
  `LeadInTag` / `PhaseTag(kind, cycle, cycles)`). `PatternRepository` on backed-up prefs: `breathe.v1.patterns`
  (≤10 custom patterns, JSON v1, entries out of range dropped with a warning), `breathe.v1.lengths` (per pattern),
  `breathe.v1.last` (Box by default and when the saved pattern is gone). Frozen v1 fixtures in
  `test/fixtures/formats/`. 100 % line coverage of domain and data. ADR 0002: no pattern export (D24).

## Pending or blocked
- **Audio (BRE-3 audio part, BRE-7):** `serenity_audio` (`CueScheduler`, `AudibleSession`, PLT-31a/b) is in open kit
  PRs #40, #43, #44, not on kit main. So `serenity.yaml` has `capabilities: [time]` and `audio.background: false`
  (no media-playback service, no `AudioServiceActivity`); both change with the kit bump that brings serenity_audio.
- **Size budget:** `size_budget_kb` is units' value (17,570) until the first CI `build-android` run measures
  breathe's own APK (no Android SDK where this was scaffolded).
- **CI:** not run yet (no GitHub repo). `kit/apps.yaml` lists only units; adding `{repo: breathe, state: building}`
  is a kit PR for later.

## Decisions taken here (not in the spec)
- A custom pattern's default length is 4 minutes, like Box.
- The time shown before Start ("15 cycles · 3:56") is the breathing time without the lead-in.
- Minutes → cycles rounds half up; Cycles → Minutes rounds to the nearest whole minute (1–60).
- The spec's editor error "cycle < 2 s" can't happen on its own (In and Out are each ≥ 1 s), so there is no separate
  check for it.

## Next
- BRE-4 `BreathSession` on `SegmentClock` (BRE-3's cue planner can come with or after it; its audio part waits).
