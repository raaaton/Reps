# Reps 1.5.26 (148) — Muscle mass

Record an optional percentage on each weigh-in. Keep exercise loads unchanged.
Migrate SQLite to 27, preserve optional values in training archives, then
reuse the period chart with a metric picker. Skip missing percentages.
Verify decimal input, editing, migration, backup and chart deltas with host
tests. Run xtool dev build and scripts/release-local.sh. Check the release
and USB copy. Review entry and chart selection on iPhone after signing.

Progress — reviewed existing weigh-ins, transfer and chart code.

Completed the editor, metric selection, SQLite 27 and training archive 16.
The v15 decoding test uses JSONEncoder to reproduce the older file because
the current exporter validates the latest version. Debug and release-local
passed outside the sandbox, including decimal, migration, restoration and
trend tests. USB readback matched. On iPhone, check 70 kg at 40.5% gives
28.35 kg, then clear the percentage and verify the weight remains.
