# Repeated exercises in workouts

## Objective

Add the same catalogue exercise to a workout more than once. Each row has its own progression, set count, order and preparation load. Recorded sets and effort stay attached to their own occurrence.

## Context and decisions

Keep existing schedule keys as assignment identifiers for migrated workouts. Preserve catalogue identity for charts and retain the existing progression-based performance history. Migrate SQLite transactionally and accept older JSON backups.

## Implementation and verification

- [x] Make workout editing, preparation, recording and history use occurrence identity.
- [x] Verify save, start, history editing and archive round trips for repeated exercises, plus the old schema upgrade.
- [x] Build and inspect the unsigned IPA and deliver through SideStore or iPhone Downloads.
- [ ] Verify the workout editor and a session on iPhone.


## Verification and delivery

The host suite reported 493 XCTest cases, one optional device fixture skipped
and zero failures, plus ten Swift Testing cases. The new regression exercises
two progressions of one catalogue item, separate set counts and results,
reordering historical occurrences, active JSON restoration, CSV history and
removal from the plan while a workout is active. Strict Swift format checks,
13 metadata tests, the native Release build and unsigned IPA inspection passed.

USB delivery placed Reps-1.5.16.ipa in Files → On My iPhone → Firefox →
Downloads. The copy read back from the device matched the inspected original
byte for byte. SideStore was reachable, but remote activation of its import
button did not open the file picker. The installed SideStore build was 137
during preflight. Physical interaction and installation of build 138 remain
to be verified.
