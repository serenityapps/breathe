# Breathe: product spec

The full spec is `specs/breathe.md` in [serenityapps/roadmap](https://github.com/serenityapps/roadmap); this file
keeps the parts an agent working here needs every time. Where they differ, the roadmap spec wins.

## Problem
Paced breathing (box breathing above all) means counting in your head, which is the thing people want to stop doing.
The iPhone has no breathing guide (Apple's is on the Watch, in/out only, no holds); stock Android has none. Store
apps put patterns behind a subscription, add streaks and nag.

## Who it is for
Anyone who wants a few minutes of paced breathing: before a meeting or a match, to wind down, during a break. Many
have their eyes closed or the phone face down.

**Job:** follow a breathing pattern for a set time without counting in your head.

## Scope for 1.0
- Presets: Box 4-4-4-4 (default, 4 min), 4-7-8 (4 cycles), Resonant 5.5-5.5 (5 min), Sigh 2+1-6 (5 min).
- Length in minutes (1–60) or cycles (1–200), saved per pattern; optional 3 s lead-in.
- A shape that grows on inhale, rests on holds and shrinks on exhale, sampled from the session clock every frame; a
  progress bar instead when Reduce Motion is on or chosen; or the whole screen in a colour you pick, brighter as you
  breathe in and darker as you breathe out.
- Soft sound cues (rising, falling, tick, end chime) that keep going with the screen locked; a haptic tick per phase.
- Pause, resume, stop with Undo; restore after the app is killed (within 1 h).
- Up to 10 custom patterns (0.5 s steps, holds may be 0).
- Screen reader: one polite announcement per phase, never per second.
- Settings: Sound cues, Guide (and Guide color), Lead-in, Keep screen on, plus core's rows.

## Out of scope for 1.0
History and stats, streaks, programmes, music or ambience, heart-rate or camera readings, breath-hold tests,
notifications (an opt-in reminder is 1.1), health claims of any kind.

## Acceptance criteria
F1–F18 in `specs/breathe.md` §4, each with its check. Status per item in `docs/STATUS.md`.
