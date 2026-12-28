# Changelog

All notable changes to this app are recorded here, following
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [SemVer](https://semver.org/).

## [Unreleased]

### Added
- The app, scaffolded from serenityapps/app-template on kit `71d5731`: names Breathe (en) and Respirar (pt, es),
  app id `org.serenityapps.breathe`, the optional one-time supporter purchase through Google Play, Play listing
  drafts in en, pt and es (BRE-1).
- Four breathing patterns: Box 4-4-4-4 (4 minutes), 4-7-8 (4 cycles), Resonant 5.5-5.5 (5 minutes) and the sigh
  (2 in, 1 more in, 6 out; 5 minutes). Lengths in minutes or cycles, kept per pattern; the last cycle ends after its
  breath out; an optional 3-second "Get ready". Custom patterns (up to 10) are stored on the phone and in its
  backup (BRE-2).
- The breathing session engine: start, pause, resume, stop with Undo, the end state with Again; a light vibration
  at each phase change while the app is open (it follows the Haptics setting); the screen stays on while a session
  runs (setting, on by default; always when sounds are off); a session the phone closed comes back paused where it
  was, within an hour (BRE-4). Sound cues are planned but silent until the audio package lands (BRE-3).
- Home: box breathing at 4 minutes is ready on first launch and starts in one tap; chips for the four presets and
  your own patterns; the pattern's steps and breaths per minute; the length in minutes or cycles with what Start
  will run ("15 cycles · 3:56"). Custom opens a simple editor (in, hold, out, hold in half seconds) or your saved
  patterns (BRE-5).
- The session screen: a shape that grows as you breathe in, rests while you hold and shrinks as you breathe out,
  following the session clock frame by frame (a static ring and a filling bar with Reduce Motion or Guide = Bar);
  the phase in large type, read once per phase by screen readers; a countdown, the cycle and the time left; pause,
  resume (or tap the shape to pause), stop with Undo; "Done · 3:56 · 15 cycles" with Again and Close at the end
  (BRE-6).
