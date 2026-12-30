# 4. Calls don't pause a session on Android in 1.0 (mixing cues hold no audio focus)

Date: 2026-12-29

## Status
Accepted for 1.0, as the reversible default. **For the maintainer to revisit** (docs/STATUS.md lists it).

## Context
breathe.md F13 wants a call, or another app taking the audio, to pause the session ("Paused: call"), and unplugged
headphones to pause it too. F7 and §8.2 want the cues to mix with other audio (profile `cues`), so the user's music
keeps playing under them.

serenity_audio (kit `1b1c464`, ADR 0010) applies the `cues` profile as `AudioSessionPolicy.mixWithOthers`. On Android
that policy requests no audio focus, so Android sends the app no focus-loss callbacks: `AudioEngine.interruptions`
and `AudibleSession`'s `interrupted` event never arrive there, for a call or for another app. On iOS the
`AVAudioSession` is activated for every policy and the system interrupts it for a call, so `interrupted` arrives.
Unplugged headphones are covered on both: serenity_audio's `becomingNoisy` merges audio_session's broadcast with
the removal of a headphone output, because Android sends the broadcast only to an app that holds focus.

The options for Android:
1. Accept the gap for 1.0: no extra focus request. During a call the cues keep playing at their volume (Android
   lowers or mutes media on its own during a call on most phones), and the session keeps running.
2. Hold transient may-duck focus for the whole session: Android would then send focus loss on a call, but every
   other app's audio is ducked for the whole session, which breaks "mixes over your music" (F7, store text).
3. Per-cue ducking (`duckOthersDuring`, as interval-timer F11): focus only around each cue; a call that starts
   between cues still sends no callback, so it doesn't close the gap reliably, and it ducks music at every cue.
4. Read the phone state (`READ_PHONE_STATE` or a telephony callback): a new permission for a breathing timer,
   against AGENTS.md's permission rule.

## Decision
Option 1. `BreathSession` maps `interrupted` to "Paused" with the call reason and `becomingNoisy` to "Paused" with the
headphones reason, so iOS and unplugging work today, and requests no extra focus on Android. `resumable` leaves the
session paused (the user resumes). Lock-screen and headset Pause, Play and Stop work on both.

## Consequences
- On Android a call doesn't pause the session; the cues and the clock keep going. The maintainer's protocol run
  (BRE-P1/P2) shows how this sounds on a real phone.
- Reversible: option 2 or 3 is a change in breathe only (a profile or a `duckOthersDuring` call per cue), and option 4
  a permission plus a kit capability. Revisit if the protocol run or users find the gap worse than ducking.
- F13's test covers the mapping with `FakeAudibleSession` (`interrupted` → Paused with reason; `becomingNoisy` →
  Paused); the Android behaviour itself can only be seen on a device.
