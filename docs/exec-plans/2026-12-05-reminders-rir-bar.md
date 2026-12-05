# Notification taps, repetitions in reserve and bar loads

## Objective

Open the relevant screen on notification taps, replace new effort entries with
repetitions in reserve (RIR), and let users include their bar in added loads.

## Decisions

Use the existing Today, Progress and Settings destinations. Resolve reminders
from their identifiers and retain requests through app activation and navigation.
RIR is recorded per exercise, with Failure, 0–2, 3–5, and 6+ choices. Preserve
legacy ratings as recorded and use reserve of at least three for load increases
when all sets meet the upper repetition target. For timed exercises, explain
the effort scale in terms of how much longer the hold could have lasted.
Enable the bar per exercise. Require the shared weight on first use and
include it once in the set composition, including bar-only loads. Editing its
weight applies to future load selections. SQLite 24, JSON 13 and CSV 5 preserve
new and legacy records.

## Implementation and verification

- [x] Reproduce reminder parsing and cover new RIR and bar rules with host tests.
- [x] Implement native navigation, entry, equipment and persistence.
- [x] Verify legacy data and transfer, strict lint, host tests and app/widget build.
- [x] Inspect and deliver the build using the standard iPhone workflow.

- [ ] Verify actual taps and training controls on iPhone.

## Progress

An independent review identified missed equipment checks for manually recorded
history and existing goals, inventory changes that could invalidate bar
configuration, and Progress presentations that could obscure notification taps.
The implementation accounts for those paths.

The host suite reported 492 XCTest cases with one optional device fixture
skipped and zero failures, and 10 passing Swift Testing cases. Strict Swift
lint, 13 metadata checks and diff whitespace checks passed. The native app and
widget builds, App Intents metadata generation and bundle inspection passed.

The standard USB helper installed Reps 1.5.15 (137) and verified the transfer.
The iPhone reports the same bundle identity, signer and entitlements. The
existing cached certificate fingerprint matches the preflight. Evidence is
in `/tmp/reps137-*.log`. The app's behavior still needs physical acceptance.

Physical checks include opening an actual workout, photo or weigh-in reminder
with Reps in front, in the background and after termination. The Notifications
test should show “Test Notification Opened”. Enable Use Bar for one exercise,
enter the weight, record a set with a backpack and change the bar weight.
Confirm a different exercise uses its own equipment setting, the old set keeps
its load, and the RIR picker appears after the final set.
