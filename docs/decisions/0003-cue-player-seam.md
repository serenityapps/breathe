# 3. Sound cues behind a CuePlayer port until serenity_audio lands

Date: 2026-12-28

## Status
Accepted (temporary; superseded when BRE-3's audio part and BRE-7 land)

## Context
breathe.md §8.1 builds `BreathSession` on serenity_audio's `CueScheduler` (PLT-31a) and `AudibleSession` (PLT-31b).
On 2026-12-28 those are open kit PRs (#40, #43, #44), not on kit main, and an app may only pin a kit SHA that is on
main (ENGINEERING §13.2). Waiting would block the session engine and both screens.

## Decision
- The session talks to sound through an app-side port, `CuePlayer` (`lib/data/services/cue_player.dart`):
  `schedule(cues)` with offsets from now, `cancelPending()`, `test(volume)`. `BreathCuePlanner` (pure) builds the
  cues from `SegmentClock.boundariesFrom`, so the offsets are already what `CueScheduler` wants.
- The app runs on `SilentCuePlayer` (plays nothing); tests use `FakeCuePlayer`, which records cues at a fake engine
  time on the same `FakeClock` as the session (SE-54).
- `serenity.yaml` keeps `capabilities: [time]` and `audio.background: false` until then.
- Restoring after process death (F14) puts the session back paused at the elapsed time of its last snapshot, not
  that time plus the time the app was dead: the snapshot is written at every phase change, every 10 s and when the
  app goes to the background, which is when Android kills it.

## Consequences
- With sounds on, nothing is heard yet and nothing keeps the session alive with the screen off; Keep screen on
  (default on) holds the screen meanwhile. F7 audio, F9 and F13 are pending in `docs/STATUS.md`.
- BRE-3 (audio) replaces `SilentCuePlayer` with an adapter over `CueScheduler` (anchor = engine time at schedule,
  horizon 2 s, refill 500 ms) and adds the generated tones; BRE-7 adds `AudibleSession` to `BreathSession` and flips
  `audio.background`. The port can then go, or stay as the adapter's interface.
