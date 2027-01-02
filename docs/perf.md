# Performance

Budgets (ENGINEERING, DELIGHT D06, D09, D11; breathe.md §8.4) and the log of what was measured. Rows marked
"protocol" are run by the maintainer on a real phone from the `test-build` APK (`docs/device-protocol.md`).

## Budgets

| What | Budget | How it is checked |
| --- | --- | --- |
| Release APK, arm64-v8a | `size_budget_kb.apk_arm64` in `serenity.yaml`: 20,714 KB (first measured APK + 10 %) | `build-android` size step on every PR fails above it |
| Download per ABI | ≤ 15 MB (D11) | protocol BRE-P13 (Play Console, App bundle explorer) |
| Cold start to first usable frame | ≤ 1.0 s on a mid-range Android phone, median of 5; fail above 2 s (D06) | protocol BRE-P5 (`adb shell am start -W org.serenityapps.breathe/.MainActivity`, TotalTime) |
| Frames in the core flow (run, pause, resume, stop, Undo; Shape and Color guides) | ≥ 99 % within 16 ms (D09) | protocol BRE-P8 (`adb shell dumpsys gfxinfo org.serenityapps.breathe`); BRE-6's scripted profile |

## What keeps it fast

- Only the preferences open before the first frame; the audio engine and tones load on the first Start with sound
  (or Test), never at launch.
- The guide is one `CustomPainter` in a `RepaintBoundary`, sampled from `SegmentClock.position` by a vsync `Ticker`
  that stops while paused; no blur or shaders (R5).
- The countdown rebuilds once per whole second, not per frame.

## Log

| Date | Build | Device | Cold start (median of 5) | Frames | Arm64 APK | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| 2026-12-30 | PR 1 CI | — | not measured yet (protocol) | not measured yet (protocol) | 18,831 KB | first measured breathe APK (SoLoud and Play Billing in); budget set to 20,714 KB (+10 %) |
| 2026-12-31 | `main` at `bdd370e` CI (PR 7) | — | not measured yet (protocol) | not measured yet (protocol) | 18,959 KB | within budget; confirmed at BRE-15 |

The scaffold's row (14,727 KB, kit 3437da9) was the template's, not a breathe build; it is gone.
