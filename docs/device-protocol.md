# Device protocol

The checks a test in CI can't make: run by the maintainer on a real phone from the `test-build` APK (breathe.md
"Maintainer protocol", critic CR-02; roadmap PLATFORM §6). They are not done-whens of any plan item; run them whenever
you choose, ideally before a store release. Log timings in `docs/perf.md` and anything else in an issue.

Reference device: the mid-range Android phone in roadmap `DECISIONS.md`. Install the arm64-v8a APK from the
repository's `test-build` release, or `adb install -r breathe-<version>-arm64-v8a.apk`.

BRE-P1 to BRE-P4 come from the spec; BRE-P5 onwards are the DELIGHT rows every app runs (release checklist).

| Row | What | How | Minutes | DELIGHT / spec |
| --- | --- | --- | --- | --- |
| BRE-P1 | Locked-screen cues | Start Box breathing for 10 min with sound on, lock the phone: every in/hold/out sound is heard; the lock-screen Pause, Play and Stop work | 10 (passive) | F9 |
| BRE-P2 | 30-minute soak | Resonant for 30 min with the screen off and music playing: the session never stops and the cues stay on the beat (battery savers, R6) | 30 (passive) | F9, R6 |
| BRE-P3 | Feel check | Box breathing with eyes closed, sound and haptics on: the cues feel calm, not alarming. Then Guide = Color in a dark room with the system dark theme: the light and dark swing feels calm (ADR 0005). Note anything harsh | 5 | F7, F8, D19 |
| BRE-P4 | Portuguese wording (optional) | Phone or per-app language Portuguese; read Home, the editor, the session, Settings, Help and tips and the store text; note anything odd in an issue | 10 | D14 |
| BRE-P5 | Cold start ≤ 1.0 s | Force-stop the app, open it from the launcher 5 times, note the median. Or 5 × `adb shell am force-stop org.serenityapps.breathe && adb shell am start -W org.serenityapps.breathe/.MainActivity` and take TotalTime. Log it in `docs/perf.md` | 5 | D06 |
| BRE-P6 | No data loss on process death | Developer options → Don't keep activities on. Pick 4-7-8 and 6 cycles, switch apps, come back: same pattern and length. Start a session, switch apps for a few seconds, come back: paused at the same phase ("Picked up where you left off"), back within 500 ms. Half-fill the editor and rotate: the edits stay. Turn the phone off and on: pattern and length kept | 5 | D22, D07 |
| BRE-P7 | TalkBack pass | TalkBack on; swipe through Home, start Box: the phase is announced once per phase ("Breathe in, 4 seconds"), never each second; the countdown is read only when focused; Pause, Stop, Undo, the row menus and the editor's steppers say what they do | 5 | D29 |
| BRE-P8 | Frames in the core flow | Developer options → Profile HWUI rendering → On screen as bars; run Box with Guide = Shape for 2 min, pause, resume, stop, Undo; then Guide = Color: bars stay under the green line. Or `adb shell dumpsys gfxinfo org.serenityapps.breathe` after the same flow: janky frames < 1 %. Log it in `docs/perf.md` (BRE-6's profile) | 5 | D09 |
| BRE-P9 | Look and feel | System dark theme on and off; Settings → Appearance overrides it; Accessibility → Remove animations on: the guide becomes the ring and bar (Color stays, changing evenly); high contrast on; largest font and display size: nothing cut off; Haptics off stops the phase tick; landscape and a 320 dp wide window (split screen) keep Start, the guide and the controls reachable; the predictive back gesture previews the screen behind; the launcher shows the icon (also themed, Android 13+) and the name Breathe / Respirar | 10 | D18, D28, D38, D40, D41, D43 |
| BRE-P10 | Per-app language (Android 13+) | Settings → System → Languages → App languages → Breathe: listed with English, Portuguese and Spanish; picking Spanish switches the app | 2 | D34 |
| BRE-P11 | Airplane mode | Airplane mode on: every preset, custom patterns, sounds and the locked screen work; Settings → Support and rate says the store isn't available | 3 | D35 |
| BRE-P12 | Notifications denied | App info → Notifications off. Start a session with sound and lock the phone: the session and its cues go on; note whether the lock-screen controls still show | 3 | D46 |
| BRE-P13 | Download size | Play Console → App bundle explorer → download size per ABI ≤ 15 MB (the APK file is larger: native libraries are stored uncompressed in it and compressed for download) | 2 | D11 |
| BRE-P14 | Crash reports | Play Console → Android vitals: no crash or ANR cluster in the core flow (system reports; there is no SDK in the app) | 3 | D37 |
