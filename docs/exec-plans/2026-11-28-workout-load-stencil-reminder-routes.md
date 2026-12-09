# Workout load, single-photo stencil and reminder routes

## Objective

Deliver the three approved Reps changes in 1.5.12. Let each exercise count a
configurable share of body weight, allow a single capture to use any vault photo
as a stencil, and open the relevant app screen when a local reminder is tapped.

## Decisions

A whole percentage from 0 to 100 applies to all progressions of an exercise and
is frozen on the workout exercise. Each newly recorded set captures the latest
weigh-in on or before its local date, rounded to the nearest gram. Missing
weigh-ins add no load. Manual entries use the workout date, while history
corrections preserve existing set contributions. Added weight still controls
backpack composition, goal calculations and existing added-weight filters.
Schema 23, training JSON 12 and workout CSV 4 preserve the new fields and read
older data. No weights are backfilled.

Single capture uses a privately displayed vault reference or None independently
of capture pose. The existing automatic same-pose reference is the initial
choice. Photo Session keeps its existing plan. Reminders route to workout
preparation or resume, the locked photo vault, body-weight entry, and notification
settings for the test reminder. Existing reminder identifiers remain supported.

## Implementation and verification

- [x] Regression tests for recorded load, history edits, transfer, and migration.
- [x] Persist settings and contributions and expose effective load in training history and trends.
- [x] Add vault stencil selection and reminder routing, with focused regressions.
- [x] Run host tests, strict lint, metadata checks, and native xtool builds and inspection.
- [x] Review the combined diff and verify the existing device identity.
- [x] Install through the standard USB helper.
- [ ] Check photo capture, the load editor and notification taps on iPhone.

## Progress

Owner approved the proposed design. Existing ROADMAP edits are outside this change.

The load, stencil and reminder regressions failed before implementation and
passed after it. The final run reported 487 XCTest cases with zero failures and
one optional device-data fixture skipped, plus 10 passing Swift Testing cases.
Strict lint and all 13 metadata checks passed. xtool compiled the app and widget,
embedded compiler-generated metadata, and inspection verified 1.5.12 (134) with
the original bundle identifiers and privacy purposes.

The standard USB helper reached Apple provisioning and exited 1 on HTTP 409
`ENTITY_ERROR`: “There are no current IOS devices on this team matching the
provided device IDs.” Direct USB postflight confirmed 1.5.11 (133) is still
installed with the same effective identity, signer and entitlements. The cached
certificate fingerprint is unchanged. No provisioning workaround was attempted.

After reconnecting the phone, installation through the usual system USB daemon
was interrupted by its `free(): invalid pointer` crash. The standard USB helper
then succeeded using a temporary unprivileged usbmuxd built from upstream
revision `78a75a31` in a private runtime directory. Signing, installation and
verification reached 100%. The iPhone reports 1.5.12 (134) with a validated
profile under the original installed identifier. Its other Reps entry is still
the 1.5.3 (120) placeholder. The temporary daemon stopped after verification.

Physical checks pending delivery include opening each reminder with the app
open, backgrounded, and terminated, tapping while a Progress sheet is open,
using an arbitrary stencil or None in a single capture, and seeing a new set's
total load and frozen contribution in History. Evidence is in
`/tmp/reps134-{host-final,lint-final,metadata-final,build-final,inspection,install}.log`.
