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
- BRE-3, planning part (F7): `BreathCuePlanner` (pure) plans a rise at each inhale and top-up, a fall at each
  exhale, a tick at each hold and a chime at the end, from `SegmentClock.boundariesFrom` (offsets from the position,
  never summed); the lead-in is silent; volume 0 plans nothing. `CuePlayer` is the seam for serenity_audio, with
  `SilentCuePlayer` in the app today and `FakeCuePlayer` (records at fake engine time) in tests.
- BRE-4 session engine (F6, F8, F10, F11, F12, F14): `BreathSession` on `SegmentClock` — statuses running,
  paused (user, restored, interrupted, noisy), stopped (Undo keeps the place), finished (end state, Again, Close),
  closed; cues planned on Start/Resume/Undo/Again and cancelled on pause/stop; `Haptics.tick()` at every phase
  change and `success()` at the end, only while visible (core's switch applies); `ScreenAwake` held while running or
  paused when Keep screen on is set or sounds are off; snapshot (`breathe.v1.snapshot`, session store, JSON v1 with
  a frozen fixture) at every state and phase change, every 10 s and when the app goes to the background; restore
  within 1 h puts the session back paused where the snapshot was written. `SessionStarter` plans (Home's total),
  starts (remembers the last pattern) and restores (drops snapshots whose pattern changed or is gone).
  `SettingsRepository` on `breathe.v1.settings` (volume 0.6, lead-in on, keep screen on, guide shape; a bad field
  falls back alone). Tests include `relaunch()` at cycle 6, 2.5 s into the exhale (restored there), a 61-minute
  relaunch (nothing to restore) and a 20-minute FakeClock run where every cue lands on a displayed boundary within
  1 ms. ADR 0003 records the CuePlayer seam.
- BRE-5 Home (F1, F2; D01, D02): the template's sample counter is gone. Chips Box · 4-7-8 · Resonant · Sigh ·
  Custom in a wrapping row; the pattern card (name, phase text "In 4 · Hold 4 · Out 4 · Hold 4", breaths per minute
  with the locale's decimal mark); Minutes · Cycles (`SegmentedControl`) and the length `Stepper` (minutes 1–60,
  cycles 1–200 or the 2 h cap) with "15 cycles · 3:56" (spoken "15 cycles, 3 minutes 56 seconds"); Start (one tap
  from a cold launch); the supporter slot below Start, idle only after 2 s with no tap and never while a session or
  sheet covers Home. Custom with no pattern opens the editor sheet (In, Hold (full), Out, Hold (empty) as 0.5 s
  `Stepper`s, In/Out ≥ 1 s, holds ≥ 0, live "Cycle 16 s · 3.75 breaths per minute", Save, Cancel); with patterns it
  opens a list sheet (pick, New pattern, the 10-pattern limit). A session the app was killed in reopens on top of
  Home. The session route is a first cut (pattern name and transport) until BRE-6. Strings in en/pt/es with
  `test/l10n/arb_files_test.dart` and locale smoke tests; goldens of Home (×4 + tablet), the editor (×4) and the
  list (light, dark); the integration test covers cold start → Start in one tap → cues planned.

## Pending or blocked
- **BRE-3 audio part:** a `CuePlayer` adapter over serenity_audio's `CueScheduler` (PLT-31a) and the tones
  generated by kit's sound script into `assets/sounds/` with credits. Waits for serenity_audio on kit main.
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
- A stopped session (Undo window) clears its snapshot: being killed during the Undo toast doesn't bring it back.
- Restore uses the snapshot's elapsed time, not the time since (ADR 0003).
- The editor has no name field yet: serenity_ui has no plain text field (only search and number fields), and
  ENGINEERING §11 puts a missing component in kit first. Unnamed patterns show as "My pattern" on Home and by their
  phase text in the list; naming comes with BRE-8.
- Home's RTL golden waits for the pseudo-locale goldens of BRE-11 (an app-level RTL image needs an RTL locale).
- The spec's editor error "cycle < 2 s" can't happen on its own (In and Out are each ≥ 1 s), so there is no separate
  check for it.

## Next
- BRE-6 Session screen.
