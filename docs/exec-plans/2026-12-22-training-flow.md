# Reps 1.5.24 (146) — training flow

## Objective
Rework the main iPhone journeys around the user's current task. Preserve the
workout engine, saved goals, privacy boundaries and the four native tabs.
Deliver a local IPA only. The owner will review it later on iPhone.

## Decisions and implementation order
1. Give native switches an independent adaptive track to distinguish the thumb.
2. Today starts with a seven-day selector. Show the selected day's actual results
   or its plan in place. Keep active-session resumption reachable, restrict new
   starts to today, and keep preparation, repeated goals and restart confirmation.
   Program groups the library above the weekly schedule and shows its contents.
3. Recompose the workout around the current set. Keep the comparison, load,
   repetitions and confirmation together. Put rest above the editable log.
   Permit correction during rest and keep progression gated by the engine.
   Present all four reserve choices directly and surface the result at completion.
4. Put Overview and Exercises at the top of Progress. Preserve the shared
   weekly section, the selectable streak, all attendance days, body weight,
   vault routes, reordering and history. Bring charts closer to their filters.
5. Review state transitions and empty/large cases, run host, lint, metadata,
   debug and release checks, inspect the packaged application and commit.

## Verification and progress
Read the 145 implementation and the recorded device feedback. Check the
selection calendar across midnight, repeat exercises, correction during rest,
timing, reservation of warm-up and stretch results, and VoiceOver labels.
On-device layout, dim/bright appearance, large text and gestures require review.

## Priority update from the owner
Start with Settings and the transitions between features. Put saved values and
practical shortcuts at the entry point. Use the same rest editor from Settings,
Today and preparation. Reuse workout time controls in Notifications and the
schedule editor. Place shared equipment, affected goals and the resulting loads
within reach of preparation and selection. Preserve session-only overrides.

## Implemented
Settings now shows saved values first. Workout reminders share the time
editor and master switch, with a field-only transaction in Notifications.
The weekly weigh-in editor is shared with Body Weight. Exercise creation
saves into the library and inserts the enabled exercise in the open workout
draft. Cancelling the workout draft leaves the library intact.

Equipment shows selectable combinations, bar activation per exercise and
affected goals. Preparation separates shared settings from single-session
weights. Corrections can use a chosen combination, including a different
composition at the same total. Unchanged weights retain the recorded
composition by default. Manual weight entry remains available.

Today, Program, rest, set entry, reserve choices, summary and Progress now
follow the flow above. No schema, identity, Live Activity or vault changes.

## Device checks deferred by request
Check switches in both appearances, Dynamic Type and VoiceOver, followed by
a draft with repeated exercises and a reminder. Try an unavailable backpack
load, a one-workout override, and correction across a rest deadline. Check
the History seam and notification taps with either Progress segment selected.

## Local verification completed
- `xtool dev build` passed for Debug.
- `bash scripts/release-local.sh` passed strict lint, host tests (499 XCTest
  passed, one device-copy skip, 10 Swift Testing passed), 15 metadata and
  style checks, Release builds, intent metadata and unsigned IPA inspection.
- Verified version 1.5.24 (146) and the existing app and widget identities.
  No device operations or publication.
