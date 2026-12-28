# 2. No export or import of custom patterns

Date: 2026-12-28

## Status
Accepted (breathe.md §7; the same reasoning as units Q5, accepted by the maintainer on 2026-12-26, "Defaults OK")

## Context
DELIGHT D24 asks that user-created data exports to an open format and imports back. Breathe's only user-created
data are at most 10 custom patterns: four numbers and an optional name each.

## Decision
No export or import in 1.0. Custom patterns, lengths, the last pattern and settings are backed-up preferences
(`breathe.v1.patterns`, `breathe.v1.lengths`, `breathe.v1.last`, `breathe.v1.settings`), so Android Auto Backup and
iCloud carry them to a new phone. The session snapshot lives in `PrefStore.session` and is never backed up (SEC-12).

## Consequences
D24 is marked N/A with this reason in the release checklist. A pattern is re-created in seconds if a backup is
missing. Revisit if the pattern limit grows or patterns gain steps the editor can't show.
