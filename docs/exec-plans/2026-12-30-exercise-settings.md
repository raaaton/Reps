# Reps 1.5.28 (150) — Exercise settings

## Objective and decisions
Use one repetition range per exercise across repetition progressions. Prefer
the base range, then the first repetition progression for timed bases. Keep
timed targets separate. Use the global rest unless overridden by the exercise.

## Steps and verification
1. Migrate SQLite and training JSON. Freeze overrides at workout start.
2. Edit both settings on the exercise. Reconcile future targets only.
3. Run host tests, strict lint, metadata, xtool Debug and release-local.sh.
4. Verify the GitHub asset and Firefox copy. Check controls, VoiceOver,
timer resumption and progressions on iPhone after installation.

## Progress
Implemented SQLite 29, training JSON 18 and CSV 6. Tested migration from
28, range propagation, rest snapshots and history round trips. Debug and
release-local.sh passed. The unsigned IPA was copied and read back through
Firefox file sharing. Physical interaction and installation remain unverified.
