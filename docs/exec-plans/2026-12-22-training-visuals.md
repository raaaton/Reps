# Reps 1.5.22 (144) — visual refresh

## Objective
Restyle existing training screens and the four tab roots with a monochrome
hierarchy inspired by the Lift gallery. Keep actions, routes, data, timing,
accessibility and privacy boundaries. No new metrics or features.

## Context and decisions
Use native lists and controls, an ink surface for focal content, strong scalable
numbers, system backgrounds, accent symbols and unchanged destructive tints.
Keep rest at the bottom with its existing modal backdrop and actions.

## Steps
1. Define shared typography and surfaces. Apply them to Today, Program and Settings.
2. Restyle active sessions, timers, sets, weekly totals, charts and summaries.
3. Check native builds, tests, bundle identity and device availability.

## Verification and progress
Baseline 1.5.21 (143). Check light/dark, large text, VoiceOver, set correction,
pause/resume/skip, charts and history on iPhone. USB device not detected initially.

Implemented the training surfaces, program rows, set and rest layouts, charts
and summaries. Strict Swift lint and host tests passed (498 XCTest including
one skip, 10 Swift Testing, 13 metadata checks). xtool dev build and the
release-local.sh workflow passed. After connection, the iPhone reported a
different installed app identifier. The unsigned IPA was transferred into
Firefox Downloads and verified byte for byte. Installation and device
checks above are pending. No changes to the store, vault or workout engine.
