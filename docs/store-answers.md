# Store answers

## Google Play: Data safety
- Data collected: none. Data shared: none.
- Encrypted in transit: not applicable (no data leaves the device).
- Users can request deletion: not applicable (no account, no server).

## App Store: privacy nutrition label
- Data Not Collected.
- Tracking: no (`NSPrivacyTracking` false in `PrivacyInfo.xcprivacy`).

## Content rating
- No user-generated content, no ads, no purchases (the template sells nothing; an app that opts into `serenity_billing` has one optional one-time supporter purchase and re-does Data safety: Google Play's billing library sends diagnostics to Google, the app itself collects nothing).

## Permissions
| Permission | Why | From |
| --- | --- | --- |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Sound cues keep pacing the session with the screen off; the media notification shows it (Play Console foreground-service declaration: `mediaPlayback`, short video, at store setup) | `audio.background: true` (sync) |
| `WAKE_LOCK` | The audio keeps running between cues with the screen off | `audio.background: true` (sync) |
| iOS `UIBackgroundModes: audio` | Cues while locked (review note: audible breathing cues while the phone is locked) | `audio.background: true` (sync) |
