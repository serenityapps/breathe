# Working on this repo (humans and AI agents)

Breathe (pt/es: Respirar), a breathing timer with box breathing first. Part of the serenityapps org: free, open
source (Apache 2.0), ad-free, tracking-free, account-free utility apps. Spec: `specs/breathe.md` in
serenityapps/roadmap.

## Non-negotiable rules
- No analytics, ads, crash reporting, or any SDK that collects data. No network calls.
- Request no permission the feature does not strictly need. Today the only ones are the store billing trio that sync
  derives from `serenity_billing` and the media-playback foreground service and wake lock that sync derives from
  `audio.background` (cues with the screen off, BRE-7).
- No health claims anywhere (app, store, screenshots); no streaks, totals or "you skipped a day"; no sound before
  Start (breathe.md §5).
- Time comes only from the injected `Clock`. The session's one time source is `SegmentClock`; the breathing shape
  samples `SegmentClock.position` on each frame and never accumulates time itself.
- UI uses only components from `serenity_ui` (serenityapps/kit, every `serenity_*` dependency at one kit SHA). No Material widgets in app code.
- Layout per ENGINEERING §3: `main.dart` is the composition root only; `app.dart`; `routing/routes.dart`; `ui/<feature>/view_models|widgets`; `domain/`; `data/repositories|services`; fakes in `testing/fakes/`.
- Files marked "managed" (the workflow, analysis options, l10n.yaml, .gitignore, the delimited Android and iOS blocks, `PrivacyInfo.xcprivacy`) are written by `serenity_tool sync`: change the kit templates, never the app.
- `dart run serenity_tool check` passes before a PR.
- Every user-facing string lives in `l10n/*.arb`. Never hard-code text.
- Every interactive widget has a semantic label; a11y guideline tests must pass.
- Every change ships with tests. Line coverage stays at 95% or more (CI gate); each feature item writes the integration test for its acceptance criteria.
- Strings in en, pt (Brazilian) and es (Latin American) in the same PR, each with an `@` description.
- `flutter analyze` with zero warnings and `dart format` clean before a PR.
- Conventional Commits. Small PRs. One plan item per PR.

## How work is organized
- `docs/PRODUCT.md`: what the app is and is not.
- `docs/plans/`: one file per phase with a checklist. Pick the next unchecked item.
- `docs/STATUS.md`: where the last session stopped and what is next, per BRE item. Update it at the end of every session.
- `docs/decisions/`: ADRs for any non-obvious choice.

## When you need the maintainer
Open an issue labeled `needs-vitor` and move on to an item that does not depend on it.
