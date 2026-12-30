# Store answers

What Breathe answers in the store consoles (breathe.md §7, R3, R4; PLATFORM §7.6; units' answers adjusted for
sound with the screen off). Google Play only for now (breathe.md §1, Q3); the App Store table is kept for when iOS
ships. Re-check every answer when a dependency, a permission or the listing changes. Rows marked **verify** are
drafted from what the app does; the console's current wording could not be checked from here.

## Permissions (release manifest, managed block)

| Permission | From | Why | If absent |
| --- | --- | --- | --- |
| `com.android.vending.BILLING` | Play Billing Library (`serenity_billing` → `in_app_purchase_android`) | the optional one-time supporter purchase | without the Play Store the purchase row says the store isn't available; breathing is unaffected |
| `android.permission.INTERNET` | Play Billing Library's Google transport | Google's library sends its billing diagnostics to Google | the app's own code never opens a connection (`network: false`, Dart network scan) |
| `android.permission.ACCESS_NETWORK_STATE` | the same transport library | it checks connectivity before sending | as above |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | `audio.background: true` (sync): audio_service's `AudioService` with `foregroundServiceType="mediaPlayback"` | sound cues keep pacing a session with the screen off; the media notification and lock screen show the pattern, the phase and the time left with Pause, Resume and Stop (F9) | install-time; with sound cues off no service starts and the screen stays on instead (F10) |
| `WAKE_LOCK` | `audio.background: true` (sync) | the audio keeps running between cues with the screen off | install-time |
| iOS `UIBackgroundModes: audio` | `audio.background: true` (sync) | cues while locked | n/a |

Not requested: `POST_NOTIFICATIONS` (the media-session notification is exempt, PLATFORM §7.1), the microphone (sync
builds `audio_session` without microphone code, ARC-13), location, camera, contacts, health data, exact alarms.
`serenity.yaml` keeps `permissions: {android: [], ios: []}`: every permission above is derived.

## Google Play: Data safety

| Question | Answer |
| --- | --- |
| Does your app collect or share any of the required user data types? | **No**: Breathe's own code collects and sends nothing. Google Play's billing library, used only for the optional purchase, sends diagnostics to Google under Google's own policies. **Verify at store setup** against Play's current Data safety guidance for the Play Billing Library; if Play asks apps to declare its diagnostics, declare exactly what that guidance names (e.g. App info and performance → Diagnostics, collected, not shared, required for the purchase) and change this row, as for units |
| Is all of the user data collected by your app encrypted in transit? | Not applicable for the app; Google's library sends over HTTPS |
| Do you provide a way for users to request that their data is deleted? | Not applicable (nothing leaves the phone from the app; uninstalling removes everything) |
| Data shared with third parties | None by the app |

Notes: patterns, lengths, the last pattern and settings stay in the app's preferences on the phone (in Android Auto
Backup, which the user controls); the running session's snapshot is in backup-excluded storage (SEC-12). The
supporter card's counters (minutes of use, sessions, days) are kept the same way and never leave the phone. The
purchase is handled by Google Play; the app only learns that it succeeded. No analytics, ads, crash reporting or
account. The Play listing's org block says the same ("We collect no data … whose billing library sends diagnostics
to Google", written by `serenity_tool store`, checked by `test/l10n/store_listing_test.dart`).

## Google Play: other declarations

| Item | Answer |
| --- | --- |
| Ads | **No**, the app contains no ads |
| App access | All functionality is available without special access (no login) |
| Content rating (IARC questionnaire) | Category "Utility, productivity, communication or other" (**verify** whether the questionnaire offers a closer one for a wellness timer); every content question **No**: no violence, sexuality, language, controlled substances, gambling, user interaction or user-generated content, no sharing of location or personal info; the purchase is a digital tip, not gambling → expected **Everyone / PEGI 3 / USK 0 / ClassInd L** |
| Target audience and content | General audience, age groups 13 and over only; not in the "Designed for Families" programme. **Verify:** selecting an age group under 13 makes Play's Families policy apply even without the programme, and the Play Billing transport libraries would then need review |
| Health apps declaration | draft below |
| Foreground service declaration | draft below |
| News app / COVID-19 / Government app | No / No / No |
| Financial features | None |
| Privacy policy URL | `https://github.com/serenityapps/breathe/blob/main/PRIVACY.md` |
| Category | Health & Fitness (**verify**: the category alone doesn't make it a health app under Play's policy; Tools is the fallback if review reads the category as a claim) |
| Contact email | the maintainer's support address (set at store setup) |

### Health apps declaration (draft, R3)

Play Console → App content → Health apps. The form's current categories could not be read from here; **verify at
store setup** and pick the closest one, then keep these answers:

- **Health features:** the app is a breathing timer. It paces a breathing pattern the user picks or makes (box
  breathing, 4-7-8, resonant breathing, a double-inhale sigh, custom patterns) with a moving shape, sounds and a
  light vibration. Pick the wellness or fitness-type category the form offers, never a medical one: it doesn't
  diagnose, treat, monitor or manage any condition, and it isn't a medical device.
- **Health data:** none. It reads no sensor, no heart rate, no Health Connect data, and stores nothing about the
  user's body or health; only the patterns and settings the user chose.
- **Claims:** none in the app, the listing or the screenshots (breathe.md §5; `test/l10n/arb_files_test.dart`
  fails on health-claim words in every string and in the store text).
- **Safety:** Help and tips opens with F18's line ("If you feel dizzy or short of breath, stop and breathe
  normally. Breathe is a timer, not medical advice."). If the form or review asks for a disclaimer in the listing
  too, add that same neutral sentence to `store/listing.yaml`, never a benefit.

### Foreground service declaration (draft, F9)

Play Console → App content → Foreground service permissions → `FOREGROUND_SERVICE_MEDIA_PLAYBACK`:

- **Task:** playing audio while the screen is off. During a breathing session with sound cues on, the app plays a
  short tone at each phase (in, out, hold) and a chime at the end, so the user can keep breathing with the phone
  locked or in a pocket. The media notification shows the pattern, the phase and the time left, with Pause, Resume
  and Stop; headset buttons work too.
- **Impact if deferred or interrupted:** the cues would stop or drift mid-session; the pacing is the feature.
- **When it starts and stops:** only when the user starts, resumes or restarts a session with sound on, while the
  app is visible; it ends when the session is stopped, finished or closed (1.5 s after the end, so the chime is
  heard). With sound cues at 0 % no service starts (the screen stays on instead).
- **Video:** the maintainer records one at store setup: start a 1-minute box breathing session with sound, lock the
  phone, hear two cycles, show the lock-screen notification, pause and resume from it, stop.

## App Store (when iOS ships)

| Item | Answer |
| --- | --- |
| App Privacy | **Data Not Collected** |
| `PrivacyInfo.xcprivacy` | written by `serenity_tool sync`: `NSPrivacyTracking` false, no tracking domains, no collected data types, required-reason APIs `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`, the app's own preferences) and `NSPrivacyAccessedAPICategoryFileTimestamp` (`C617.1`, kit core) |
| Background audio (review note) | audible breathing cues while the phone is locked (`UIBackgroundModes: audio`); `serenity_tool store` writes `store/review-note.md` once `ios` is in `stores` |
| Age rating | 4+ |
| In-app purchase | one non-consumable, `org.serenityapps.breathe.supporter`, unlocks nothing |
| Export compliance | uses no encryption beyond the OS's (`ITSAppUsesNonExemptEncryption` false) |
| Listing data line | "No data tracking" (the App Store block; Apple rejects naming another platform, kit ADR 0008) |

## Names (R4): what was checked on 2026-12-30

Not a legal clearance search. What was looked at, and how:

- **USPTO records, through Justia's public mirror** (not USPTO's own search or TSDR, which weren't used; Justia's
  copy may be out of date):
  - `BREATHE`, reg. 4311581 (serial 85516531, FitOrbit, Inc.): shown as registered, class 9 "graphical user
    interface software that provides web-based access to applications and services"; its class 44 services were
    partly cancelled in 2015. Whether its Section 8 maintenance was filed isn't shown. A same-word class 9 mark is
    the one to look at before publishing in the US.
  - `BREATHE`, serial 87898910 (class 38, streaming guided meditation): abandoned in 2019.
  - `COHERENT BREATHING`, serial 78570550 (class 9, Stephen B. Elliott): abandoned in 2006. A second
    `COHERENT BREATHING` filing for the same owner, serial 78757728 (workshops and seminars), is listed; its page
    couldn't be fetched, so whether it is registered is **not known**. The preset stays "Resonant", as the spec
    chose, which keeps clear of the term either way.
  - `RESONANT`: one web search for breathing-related marks turned up only other words (RESONANCE HEALING,
    RESONANCE THERAPY, RESONATE). That is not a search of the register for "Resonant" and settles nothing.
- **Apple:** a web search result says Apple's watchOS "Breathe" app is now called "Mindfulness" (Wikipedia's
  article; the page itself wasn't read). The title is "Breathe: Box Breathing Timer", the common word plus what it
  does (PLATFORM §7.6), and the store text never refers to Apple's app.
- **Not checked at all:** USPTO's own search, INPI (Brazil), EUIPO, the WIPO Global Brand Database, and other
  store listings named "Breathe". **For the maintainer, before publishing:** search INPI and USPTO for BREATHE and
  RESPIRAR in classes 9, 41 and 44. If a live class 9 mark is a problem, keep the descriptive part of the title
  ("Box Breathing Timer") and change the name word.
