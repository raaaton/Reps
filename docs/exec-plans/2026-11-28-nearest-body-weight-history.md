# Nearest body weight in workout history

## Objective

Apply an exercise's body-weight contribution to every recorded performance,
including history created before the feature. Resolve the nearest recorded
Body Weight measurement by the workout date shown in History.

## Decisions

Search both sides of the workout date. Prefer the earlier measurement when
distances tie. The current exercise percentage applies to its history and all
its progressions. Archived definitions and detached workout definitions are
used when the active exercise is unavailable. A missing measurement or zero
percentage leaves the set with its actual added weight. Trend metrics and
history use the same calculation. Backdated weigh-ins and history date edits
are reflected the next time the data are loaded. Keep the existing SQLite,
CSV and JSON formats.

## Implementation and verification

- [x] Update repository regressions for old sets, nearest-date selection, tie,
  weighing edits and deletion, history date corrections, and transfers.
- [x] Resolve the historical contribution on read without rewriting older sets.
- [x] Run host tests, lint, metadata checks, native build and bundle inspection.
- [x] Verify same-identity USB delivery and record physical review limits.

## Progress

The owner requested retroactive coverage and the closest available measurement.

The initial regressions failed on historical sets with a zero or missing captured
contribution and on deletion of the only measurement. The final suite reported
487 XCTest cases, zero failures and one optional personal-copy fixture skipped,
plus 10 passing Swift Testing cases. Strict lint, 13 metadata tests, native
xtool builds, app/widget metadata embedding and unsigned inspection passed.

USB delivery of 1.5.13 (135) succeeded through the temporary unprivileged USB
daemon and the standard helper. Device inspection verified the original app
identity, signer and entitlements with a validated profile. The separate
placeholder retained its prior state. The historical chart display with owner
data remains for physical review. Evidence is in
`/tmp/reps135-{host-final,lint-final,metadata,build-final,inspection,install}.log`.
