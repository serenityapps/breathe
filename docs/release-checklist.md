# Release checklist (DELIGHT D01–D46)

Run for breathe 1.0 on 2027-01-02 against `main` at `bdd370e` (kit `a0a7724`, workflows `e246f9a`; CI green there,
arm64-v8a APK 18,959 KB). ✅ met (how it is checked), N/A with a reason, **protocol** for rows only a real phone can
check (`docs/device-protocol.md`), ❌ open with what blocks it. Copy into the RC PR (BRE-16) and update there.

| Item | State | Evidence |
| --- | --- | --- |
| D01 Opens straight on the tool | ✅ | Home is the tool: Box at 4 min selected, Start ready; no onboarding, sign-up, permission dialog or "what's new" (`home_screen_test.dart` "first launch", integration test) |
| D02 Core task ≤ 2 taps | ✅ | 1 tap (Start) from a cold launch; another preset 2 taps (breathe.md §2). Integration test: cold start → Start in one tap → cues planned |
| D03 Defaults from the device | ✅ | Language from the device; 0.5 s values and breaths per minute with the locale's decimal mark (`NumberFormat` in `lib/ui/core/pattern_labels.dart`), durations as m:ss. Measurement system, 12/24 h and first day of week: N/A (no units, clock times or dates) |
| D04 Tips | ✅ | No tip sits over a control, so none can come back once closed; every tip (safety line first, each preset, custom patterns, the screen off, why no streaks) is in Settings → Help and about → Help and tips (`lib/ui/settings/widgets/help_tips.dart`, F18 tests in `session_settings_test.dart`) |
| D05 Native launch screen only | ✅ | Flutter's `LaunchTheme` (`android/app/src/main/res/values/styles.xml`); no splash package, widget or delay |
| D06 Cold start ≤ 1.0 s | **protocol** | BRE-P5. Only the preferences open before `runApp` (`lib/main.dart`); the audio engine waits for the first Start with sound (`docs/perf.md`) |
| D07 Resume ≤ 500 ms, exact state | ✅ / **protocol** | Last pattern and lengths saved on change; a running session snapshots at every state and phase change, every 10 s and when the app is hidden, and comes back paused at the same place (F14, relaunch tests in `breath_session_test.dart`). Timing: BRE-P6 |
| D08 Feedback within 100 ms, results within 400 ms | ✅ | serenity_ui controls give `PressableFeedback`; nothing waits on I/O before it shows: Home's total and the editor's cycle line change with each step (widget tests) |
| D09 ≥ 99 % frames within 16 ms | **protocol** | BRE-P8. The guide is one `CustomPainter` in a `RepaintBoundary` on a vsync `Ticker` that stops when paused (`lib/ui/core/breath_guide.dart`); the custom list holds ≤ 10 rows. BRE-6's scripted profile is still unrun (no device or emulator here) |
| D10 Progress for work over 2 s | N/A | Nothing takes over 2 s: preferences only; the tones load in the background and a session whose tones fail runs as with sounds off |
| D11 Download per ABI ≤ 15 MB | **protocol** | BRE-P13. The arm64 APK file is 18,959 KB (Flutter, SoLoud and Play Billing native code stored uncompressed); Play compresses it for download. A download size over 15 MB needs a line in roadmap `DECISIONS.md` |
| D12 One primary action, ≤ 5 destinations | ✅ | Home: Start; session: Pause/Resume (Again at the end); editor: Save. Destinations: Home and Settings (the session is a flow from Start) |
| D13 Icon-only controls labelled | ✅ | `SerenityIconButton` and `TransportControls` carry screen-reader labels and tooltips (Settings, Back, Pause, Resume, Stop, "Options for Calm", the name field's clear button); CI `labeledTapTargetGuideline` via `expectAccessible` |
| D14 Plain language | ✅ / **protocol** | Sentence case, en/pt/es with descriptions; `test/l10n/arb_files_test.dart` fails on health-claim words in any string and in the store text; pt read: BRE-P4 |
| D15 Settings ≤ 12 items, working defaults | ✅ | 8 rows (9 with Guide = Color): Sound cues (60 %), Guide (Shape), Lead-in (on), Keep screen on (on), Appearance (System), Haptics (on), Support and rate, Help and about (`session_settings_test.dart`) |
| D16 Forgiving input | ✅ | No typed numbers: 0.5 s `Stepper`s with hold-to-repeat that can't leave the valid range (In and Out ≥ 1 s). The name field trims, counts an emoji as one character and has a clear button (`pattern_editor_test.dart`) |
| D17 Non-blocking confirmations | ✅ | Delete shows "Deleted Calm" with Undo; Stop shows "Stopped · 1:10" inline with an Undo toast; a saved pattern is selected on the Home card; switches and the slider show their state |
| D18 Animations 100–300 ms, Reduce Motion | ✅ / **protocol** | The guide's slow motion is the content, paced by the pattern. With Reduce Motion, Shape becomes the static ring and bar (F5, goldens) and Color changes linearly (maintainer: "Keep Color", ADR 0005; at most one swing a second, `color_guide_test.dart`). Other transitions use serenity_ui motion tokens. BRE-P9 |
| D19 Haptics: system patterns, switch | ✅ | Core `Haptics.tick()` (light impact) at each phase change and `success()` at the end, only while visible; core's Haptics switch stops both (F8 tests in `breath_session_test.dart`) |
| D20 One-tap copy, confirmed | N/A | A timer: there is no result or value to copy |
| D21 Undo for destructive actions | ✅ | Deleting a pattern and Stop both have Undo toasts (`custom_patterns_test.dart`, `session_screen_test.dart`). Back from a session ends it without Undo by design: a session is not saved data ("Back ends the session" test) |
| D22 No data loss | ✅ / **protocol** | Patterns, lengths, last pattern and settings persisted; a session killed mid-way restores within 1 h (F14, `relaunch()` at cycle 6); rotation doesn't recreate the activity (Flutter's `configChanges`). Device: BRE-P6 |
| D23 Migrations tested | ✅ | Every stored shape is still v1; `test/data/codecs/format_fixtures_test.dart` reads the frozen v1 fixtures in `test/fixtures/formats/`, 0.1.0's settings file included, and checks this build writes them back unchanged |
| D24 Export / import | N/A | At most 10 four-number patterns, re-created in seconds; Auto Backup and iCloud carry them (ADR 0002) |
| D25 Errors next to their cause | ✅ | "Couldn’t save the pattern. Try again." in the editor with the input kept; "Sound isn’t available right now" under the slider; "Sound isn’t available, so the screen stays on" on the session screen; at 10 patterns the list explains the limit |
| D26 Touch targets | ✅ | CI: `expectAccessible` (Android and iOS tap-target guidelines) on Home, the custom list and row menu, Rename, the editor, the session (running, paused, done, colour guide), Settings and its sheets, Help and the supporter card (`docs/a11y.md`) |
| D27 Contrast | ✅ | CI: `textContrastGuideline` on the same screens; high-contrast dark goldens of Home, the editor and the session; the colour guide keeps text ≥ 4.5:1 at every 1 % and on every frame (`color_guide_test.dart`) |
| D28 200 % text | ✅ | `test/ui/layout/word_breaks_test.dart` walks every screen and sheet at 2× on a 320 dp phone in en, pt, es, en-XA and ar-XB and fails on overflow or a break inside a word; 2× goldens of Home, the editor and the session |
| D29 TalkBack / VoiceOver | ✅ / **protocol** | CI: labelled targets; the phase label is a polite live region that changes once per phase, the countdown is read on focus and never live (F16 tests in `session_screen_test.dart`); TalkBack pass: BRE-P7 |
| D30 No colour-only signals, tap alternatives, no timed info | ✅ | Every guide shows the phase label and countdown in text; a tap on the guide pauses and so does the Pause button; the row menu is a button; toasts have Close and stay while a screen reader is on (serenity_ui); the stopped state stays inline |
| D31 No hard-coded strings | ✅ | CI: `test/l10n/arb_files_test.dart` (every key in en/pt/es with descriptions, placeholders kept); all strings in `l10n/` |
| D32 Locale formatting | ✅ | `NumberFormat` with the locale (`pattern_labels.dart`); durations through core's `spokenDuration` and serenity_ui's `TimerReadout` |
| D33 Pseudo-locale run | ✅ | CI: en-XA and ar-XB goldens of Home, the editor, the session and Settings (`testing/pseudo/`, BRE-11), and the 2× word-break walk in both |
| D34 1.0 languages; Android 13+ per-app language | ✅ / **protocol** | en, pt (Brazil), es (Latin America) ship; sync wrote `res/xml/locales_config.xml` + `android:localeConfig` and the localized name Breathe / Respirar (`app_icon_test.dart`); the per-app language picker on a phone: BRE-P10 |
| D35 Works in airplane mode | ✅ / **protocol** | `network: false`; the app's code never uses the network; `INTERNET` is in the APK for Play Billing's diagnostics only (kit ADR 0008). BRE-P11 |
| D36 Tests | ✅ | Coverage 99.95 % of lines on `main` (CI gate 95 %); goldens light, dark, 2×, high contrast and pseudo-RTL; `integration_test/app_test.dart` runs on the emulator in CI (green on `main`) |
| D37 No known crash | **protocol** | The integration test passes in CI; Play vitals before each release: BRE-P14 |
| D38 System back | ✅ / **protocol** | Back closes sheets; on the session it ends the session and clears its snapshot (`PopScope`, tested); target SDK 36, where predictive back is on by default; on a phone: BRE-P9 |
| D39 System share sheet, selection, keyboards | ✅ | The name field uses the system keyboard and text selection. Share: N/A (nothing to share). The colour picker is serenity_ui's own because Android has no system colour picker (iOS isn't a 1.0 store target) |
| D40 Edge to edge, 320 dp, ≥ 840 dp, landscape | ✅ / **protocol** | `SerenityScaffold` safe areas; Home's content capped and centred; tablet goldens of Home and the session; 320 dp in the word-break walk; landscape and insets: BRE-P9 |
| D41 System theme, manual override | ✅ | Follows the system; core's Appearance row overrides; goldens of every screen in light and dark |
| D42 Empty, loading, error states | ✅ | Empty custom list: "Make your own pattern" + New pattern (tested); no loading state (preferences open before the first frame); errors as in D25 |
| D43 Icons | ✅ / **protocol** | Adaptive icon with the Android 13 monochrome layer and legacy mipmaps, iOS 1024 px default/dark/tinted, Play 512 px icon, from `assets/icon/*.svg` by `tool/gen_icons.py` (`docs/icon.md`, `test/platform/app_icon_test.dart`). Not yet seen on a real launcher: BRE-P9 |
| D44 About | ✅ | Core's Help and about: version, Apache 2.0, source link (`sourceUrl` in `lib/app_dependencies.dart`), open-source licences, "This app collects no data" (kit's `help_and_about_test.dart`) |
| D45 No interruption in the first session; one message in the app's life | ✅ | No permission prompt (`POST_NOTIFICATIONS` is never requested); the supporter card shows from the 3rd session on the 2nd day, idle on Home only, once (`test/ui/home/supporter_card_test.dart`) |
| D46 Usable with notifications denied | ✅ / **protocol** | No notifications of its own; the only one is the media-session control of a session the user started with sound (exempt from `POST_NOTIFICATIONS`). With notifications off: BRE-P12 |

Count: 28 ✅, 3 N/A, 4 protocol, 11 ✅ / protocol (checked in CI, finished on a phone), 0 ❌.

## Before each release

- [ ] CI green on `main`; size budget green (`size_budget_kb.apk_arm64`: 20,714 KB in `serenity.yaml`).
- [ ] `docs/device-protocol.md` rows done for this release.
- [ ] CHANGELOG has the release section; version bumped in `pubspec.yaml`.
- [ ] Store listing reviewed in en, pt and es (`store/listing.yaml`; `serenity_tool store`).
- [ ] Screenshots updated (`store/screenshots/`).
- [ ] `docs/store-answers.md` still true.
- [ ] When `notify.system_changes` or `homewidget` is set: notification-shade taps, widget taps and a real reboot checked.
