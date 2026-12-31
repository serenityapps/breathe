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

## Google Play Console, step by step

Checked against Google's Play Console help pages on 2026-12-31. Answer in this order; most forms live under
**Policy → App content** (older menus: Monitor and improve → Policy and programs → App content). Where the live
screen's wording differs from what's written here, go by the meaning and fix this file. **Verify** marks the few
labels Google's help doesn't show.

### 1. Create app (Home → Create app)

| Field | Answer |
| --- | --- |
| App name | `Breathe: Box Breathing Timer` (the store title; you can change it later, max 30 characters on the listing) |
| Package name | `org.serenityapps.breathe` (permanent; must match the build exactly) |
| Default language | English (United States) – en-US |
| App or game | App |
| Free or paid | **Free** (permanent: a free app can never become paid; the supporter purchase is an in-app product) |
| Contact email | your support address (shown publicly on the listing) |
| Declarations | tick all: Developer Program Policies, US export laws, Play App Signing Terms of Service |

### 2. Privacy policy

`https://github.com/serenityapps/breathe/blob/main/PRIVACY.md`. The same policy is linked inside the app (Settings → Help and about).

### 3. App access ("Sign-in details" on newer consoles)

Nothing is restricted: no account, no login, no membership, no location lock. Pick the option that says all
functionality is available without special access (some consoles show it as a **No** to "is any content restricted").
**Verify** the label.

### 4. Ads

**No, my app does not contain ads.** The supporter card isn't an ad, and the app promotes no other apps.

### 5. Content rating (IARC questionnaire)

1. Email for IARC: your support address.
2. Category: the one for apps that aren't games, social networks or news/reference (**verify** the exact label; it is
   the general "all other app types / utility" category).
3. Answers:

| Question group | Answer |
| --- | --- |
| Violence, sexuality, language, crude humor | No to every question |
| Alcohol, tobacco, drugs; criminal instruction; hate symbols | No |
| Gambling, simulated gambling, casinos | No |
| Users can interact or exchange content (chat, comments, sharing photos, user-generated content) | No |
| Shares the user's location with others | No |
| **Digital purchases** (users can buy digital goods in the app) | **Yes**: the optional one-time supporter purchase |
| Unrestricted internet access (browser, open web content) | No |

Expected result: the lowest ratings (ESRB Everyone, PEGI 3, USK All ages, ClassInd All ages), with an
"In-app purchases" note. Submit, then check the summary.

### 6. Target audience and content

1. **Target age:** tick **13–15**, **16–17** and **18 and over**. Leave **5 and under**, **6–8** and **9–12**
   unticked. Any group under 13 brings in Google's Families policy (only Families-certified SDKs, extra review),
   and Google's billing library would then need that review too.
2. **App details / appeal to children:** if asked whether the store listing could unintentionally appeal to
   children, answer **No**: the listing has no cartoon characters, toys or child-directed wording. (Answering Yes
   shows a "Not designed for children" label.)
3. **Ads:** not shown (no ads).
4. **Store presence:** Teacher Approved doesn't apply (not for under-13s).

Don't tick "Restrict minor access": it only appears when 18 and over is the sole group.

### 7. News and magazine apps

**No**, not a news app.

### 8. COVID-19 contact tracing and status apps

If the section is still listed: **my app is not a publicly available COVID-19 contact tracing or status app**.

### 9. Data safety

Google requires the form even for apps that collect nothing, and counts data sent by libraries inside the app.
Breathe's own code sends nothing, but Google Play's billing library (kept for the supporter purchase on
2026-12-27, "Keep billing, reword text") sends usage and connection diagnostics to Google. Google gives no guidance
on whether that counts (its SDK Index entry says "Data safety section guidance: Not provided"), so declare it, which
also matches the listing's line that the billing library sends diagnostics to Google:

| Screen | Question | Answer |
| --- | --- | --- |
| Data collection and security | Does your app collect or share any of the required user data types? | **Yes** |
| | Is all of the user data collected by your app encrypted in transit? | **Yes** |
| | Which methods of account creation does your app support? | **My app does not allow users to create an account** |
| | Do you provide a way for users to request that their data be deleted? | **No** (nothing of theirs is stored off the phone; uninstalling removes everything) |
| Data types | Select the types | only **App info and performance → Diagnostics** |
| Diagnostics | Collected, shared, or both? | **Collected** (not shared) |
| | Processed ephemerally? | **No** |
| | Required or optional? | **Data collection is required** (users can't turn it off) |
| | Why is it collected? | **App functionality** |

Leave every other type unticked: purchase details stay with Google Play (the payment-service exemption) and the
app keeps favorites, settings and the purchase flag on the phone only. If Google ever confirms the billing
library's logging needn't be declared, change the first answer to **No**.

### 10. Government apps

**No.**

### 11. Financial features

**My app doesn't provide any financial features.** (A one-time tip is not a financial feature.)

### 12. Health apps

Tick **Health and fitness → Stress Management, Relaxation, Mental Acuity** and nothing under Medical. On the
follow-up page, if asked:

- **What it does:** a breathing timer. It paces a breathing pattern the user picks or makes (box breathing, 4-7-8,
  resonant breathing, a double-inhale sigh, custom patterns) with a moving shape, a full-screen colour, sounds and a
  light vibration. It doesn't diagnose, treat, monitor or manage any condition and isn't a medical device.
- **Health data:** none. No sensors, heart rate or Health Connect; it stores only the patterns and settings chosen.
- **Claims:** none in the app, the listing or the screenshots (`test/l10n/arb_files_test.dart` fails on health-claim
  words).
- **Safety:** Help and tips opens with "If you feel dizzy or short of breath, stop and breathe normally. Breathe is a
  timer, not medical advice." 

### 13. Advertising ID

**No**, the app doesn't use an advertising ID. CI's permission check fails the build if `AD_ID` ever enters the
manifest, so this stays true.

### 14. Foreground service permissions

Breathe declares one type, **mediaPlayback** (`FOREGROUND_SERVICE_MEDIA_PLAYBACK`). No exact alarm, Health Connect
or high-risk permission.

| Field | Answer |
| --- | --- |
| Feature | Plays the breathing session's sound cues while the screen is off: a short tone at each phase (in, out, hold) and a chime at the end, so the user can keep breathing with the phone locked or in a pocket. The media notification shows the pattern, phase and time left with Pause, Resume and Stop; headset buttons work too |
| Impact if deferred or interrupted | the cues stop or drift mid-session; the pacing is the feature |
| When it runs | only when the user starts, resumes or restarts a session with sound on, while the app is visible; it ends when the session stops, finishes or is closed. With sound cues at 0 % no service starts |
| Video link (required) | an unlisted YouTube video you record: start a 1-minute box breathing session with sound, lock the phone, hear two cycles, show the lock-screen notification, pause and resume from it, stop. Google's rule: playback must be started by the user |

### 15. Store settings (Grow users → Store presence → Store settings)

| Field | Answer |
| --- | --- |
| App or game / category | App / **Health and Fitness (Tools if review reads the category as a health claim)** |
| Tags | up to five from Google's list that describe a breathing or relaxation timer |
| Email | your support address (required, public) |
| Website | `https://github.com/serenityapps/breathe` (optional, public) |
| Phone | leave empty (optional, public) |

### 16. Main store listing

| Item | Where it is |
| --- | --- |
| App name, short and full description | `fastlane/metadata/android/<locale>/` (en-US, pt-BR, es-419), written by `serenity_tool store` from `store/listing.yaml`; add pt-BR and es-419 under "Manage translations" |
| App icon, 512 × 512 PNG | `store/icon-512.png` |
| Feature graphic, 1024 × 500 (required) | `store/feature-graphic.png` |
| Phone screenshots (2–8; 4+ at 1080 × 1920 for promotion) | `store/screenshots/<locale>/` |

### 17. In-app product and payments

After the first bundle is uploaded: **Monetize → Products → In-app products → Create product**, ID
`org.serenityapps.breathe.supporter` (permanent), name "Supporter", your price. Selling needs a **payments profile**
(Play Console → Setup → Payments profile). On a personal developer account, selling makes Google show your full
address on the listing; an organization account shows the company's.

### 18. Testing and release

- **Internal testing:** Testing → Internal testing → Testers: create an email list with your own address, save, and
  open the opt-in link on your phone. The first bundle is uploaded by hand (the GitHub run keeps it as
  `play-first-upload`); after that, a merged version bump uploads by itself and production waits for your approval
  in the GitHub run.
- **Personal account created after 13 Nov 2023:** production needs a closed test with at least **12 testers opted in
  for 14 days in a row** first, then **Apply for production** on the Dashboard. Organization accounts skip this.
- **Before production:** every App content section above complete, the listing with the feature graphic and
  screenshots, and the in-app product active.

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
