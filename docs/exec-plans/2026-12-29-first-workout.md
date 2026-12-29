# Reps 1.5.27 (149) — First workout

## Objective
Start a fresh installation with no personal plan, exercise library, equipment
items or records. Preserve all existing installations and explicit restores.

## Decisions and steps
1. Move historical sample data to host tests. Keep normal preferences and
   the generic skills reference library. Exclude the demonstration CSV.
2. Use an optional Today empty state to create an enabled workout for today
   or import a backup. Reuse the editors for exercises and equipment.
3. Check clean creation, reopening, the first workout and existing installs.
   Run strict lint, host and metadata tests, xtool and IPA inspection.

## Progress
Confirmed the published 1.5.26 hash and the schedule and equipment inserts.
No personal database was packaged. Physical first-launch review is pending.

Completed the empty state, direct exercise creation, equipment setup and
import links. SQLite 28 reserves zero for an unconfigured backpack. Older
positive weights survive migration. Archive 17 supports that empty state.
The original fresh-install test failed on prefilled content and a busy
weekday. It now passes, including the first session after reopening.
Upgrade and v16 import tests retain schedules and equipment. Debug, strict
lint, 505 XCTest cases, 10 Swift Testing cases and 15 metadata checks passed.
One personal-device test skipped. Release 149 passed unsigned inspection.
The demo CSV and seven historical seed strings present in 148 are absent.
No iPhone was connected. Check first launch on a clean device, create an
exercise, save and start the session. Separately check an in-place upgrade
and a backup restore. Do not delete the owner's installed copy for testing.
