# Candidate 1.5.4 (123) — optional encrypted vault backup

## 31 December 2026 — Reps 1.5.31 (153)

See the [dumbbell load labels milestone](exec-plans/2026-12-31-dumbbell-load-labels.md).

## 31 December 2026 — Reps 1.5.30 (152)

See the [Available Loads milestone](exec-plans/2026-12-31-available-loads.md).

## 31 December 2026 — Reps 1.5.29 (151)

SQLite schema 30, training JSON 19 and CSV 7. Earlier versions remain readable. See the [milestone checks](exec-plans/2026-12-31-dumbbells.md).

## 30 December 2026 — Reps 1.5.28 (150)

Debug and Release builds passed, including strict lint, 507 passing XCTest
cases (one additional device fixture skipped), 10 Swift Testing cases and
15 metadata checks. Inspected the unsigned IPA and widget. Firefox Downloads
matched the local IPA byte for byte via USB. Installation and UI review pending.

## 29 December 2026 — Reps 1.5.27 (149)

Debug, Release, strict lint, 505 XCTest cases, 10 Swift Testing cases and
15 metadata checks passed. One device-copy test skipped. Unsigned IPA and
widget verified. No CSV or personal database. No USB device detected.
See [First workout](exec-plans/2026-12-29-first-workout.md) for device checks.

## 29 December 2026 — Reps 1.5.26 (148)

Debug and Release passed, including strict lint, 502 XCTest cases (one
additional device-copy case skipped), 10 Swift Testing cases and 15 metadata
checks. Verified the unsigned IPA and widget. USB readback matched.
Signing, installation and physical review remain pending.

## 22 December 2026 — Reps 1.5.25 (147)

Debug, Release, strict lint, 499 XCTest cases, 10 Swift Testing cases and
15 metadata checks passed. One test requiring a personal device copy skipped.
The unsigned IPA contains the updated catalog and fallback. USB readback
matched the local IPA. Home Screen review remains pending.

## 22 December 2026 — Reps 1.5.24 (146)

The Debug build and local release script passed. Strict Swift lint passed.
Of 500 XCTest cases, 499 passed and the personal device copy test was skipped.
All 10 Swift Testing cases and 15 metadata and style checks passed.
Inspected the unsigned IPA with one widget and the existing identifiers.
No transfer, installation or physical device review was attempted.

## 22 December 2026 — Reps 1.5.23 (145)

Strict lint, 498 XCTest cases (one skipped), 10 Swift Testing cases and
14 metadata and style checks passed after the Debug build restored the
app bundle required by the metadata tests. Release and unsigned inspection
passed. Verified the Firefox Downloads copy byte for byte. The iPhone had
1.5.22 under the existing alternate identifier. Installation and visual checks
remain pending.

## 22 December 2026 — Reps 1.5.22 (144)

Strict lint, 498 XCTest cases (one skipped), 10 Swift Testing cases and
13 metadata checks passed. Debug and Release xtool builds and unsigned IPA
inspection passed. The iPhone still had 1.5.21 with a different installed
bundle ID. Delivered the unsigned IPA via Firefox Downloads and compared
all bytes over USB. Installation with the existing signer and physical
visual review remain pending.

## 19 December 2026 — Reps 1.5.21 (143)

Start Again carries the original workout ID from Today through preparation.
The repository checks the original status, schedule, day and end time before
creating an attempt. A regular start still resumes an active workout. The
cancellation of a valid second attempt leaves the completed row intact.

Strict Swift lint, 498 XCTest cases (one skipped), 10 Swift Testing cases,
13 metadata checks and the native build and unsigned IPA inspection passed.
The IPA was copied to Firefox → Downloads and verified by reading it back
over USB. Installation uses the existing AltStore signing identity.

## 19 December 2026 — Reps 1.5.20 (142)

A private IPA embeds a first-launch repair of one existing workout row.
The temporary repair and its device-copy test are excluded from the source
commit. The shared backup validator accepts a missing effort value while
retaining validation of supplied values and completed sets.

The repair passed against a temporary copy of the device database, including
a second execution and a comparison of the other workouts. Swift lint, 499
XCTest cases (one skipped), 10 Swift Testing cases, 13 metadata checks and
unsigned IPA inspection passed. The private file was copied to Firefox →
Downloads on the iPhone and verified by reading it back. The installed app
uses a different signing team from the local xtool certificate. AltStore
installation and first launch are pending.

## 18 December 2026 — Reps 1.5.19 (141)

The app and widget use matching version and build numbers. Deliver the unsigned
IPA through the existing SideStore installation to preserve its app identity.
On iPhone, verify that opening with an undecided iOS permission shows the native
prompt, that reopening after either answer leaves the choice in place, and that
the test notification arrives after granting access.

## 12 December 2026 — Reps 1.5.17 (139)

SQLite 26 adds attendance_plan. JSON 15 includes the calendar changes.
Restoring earlier archives reconstructs dates from matching completed workouts
and today's enabled schedule. CSV imports preserve the local calendar plan.
The connected build 138 uses a team-suffixed bundle identifier. Preserve
its signing identity and existing container when updating.


## 12 December 2026 — SideStore delivery

Reps 1.5.16 is built as an unsigned Release IPA using xtool. On the iPhone,
import the new IPA through SideStore over the existing SideStore installation.
SQLite schema 25 retains existing row keys and recorded occurrences. Training
JSON 14 retains repeated assignments and continues to accept old archives.
[Implementation and verification](exec-plans/2026-12-12-repeated-workout-exercises.md)

## 5 December 2026 — reminders, reserve and bar 1.5.15 (137)

SQLite schema 24, JSON v13 and CSV v5 retain previous effort and load records.
492 XCTest cases (one skipped), 10 Swift Testing cases, 13 metadata checks,
strict lint, native app/widget builds and bundle inspection passed. The USB
helper installed build 137. Direct postflight verified the existing identity,
signer, entitlements and cached certificate. Physical interaction checks remain
pending. [Implementation and verification](exec-plans/2026-12-05-reminders-rir-bar.md)

## 28 November 2026 — workout load, stencils and reminders 1.5.12 (134)

Training schema 23 and JSON v12 preserve body-weight contribution without
backfilling older records. Host tests, strict lint, 13 metadata checks and native
app/widget build and inspection passed. USB installation stopped at Apple
provisioning HTTP 409 `ENTITY_ERROR`, “There are no current IOS devices on this
team matching the provided device IDs.” Postflight verified 1.5.11 (133) remains
installed with the existing identity, capabilities and certificate.
The subsequent retry used the standard USB helper with a temporary user-space
usbmuxd after the system daemon crashed. Installation and verification reached
100%. The phone reports 1.5.12 (134) under the original installed identity with
a validated profile. Physical app behavior remains to be checked.
[Implementation and verification](exec-plans/2026-11-28-workout-load-stencil-reminder-routes.md)

## 21 November 2026 — historical progression editor 1.5.11 (133)

480 XCTest / zero failures (10.656 s), 10 Swift Testing / zero failures,
strict recursive Swift lint, 13 metadata checks and diff whitespace checks pass.
Two independent review findings reproduced RED then GREEN: dropped recorded rests/
unrelated interrupted sets, and duplicate point identities for legacy occurrences
retagged to one progression. The targeted41tests pass after fixes.

Native SwiftUI compilation exposed a type-check timeout in chart label text;
typed String helpers resolve it. Corrected real native build10.83s, metadata
regeneration, embedding2.21s and unsigned 1.5.11(133) app/widget inspection pass.
No schema/format/dependency/SDK/capability change. Standard USB helper exits0/install+verification100%; direct postflight confirms
1.5.11(133), unchanged identity/signer/entitlements/exact certificate, valid app/widget
CMS profiles, and identical rows in all 28 training tables. See the ExecPlan. Logs: /tmp/reps133-{host-final,lint-final,
metadata-final,build-corrected,embedded-build-final,inspection,install}.log.
No GitHub push or public release requested. Physical acceptance remains pending.

## 21 November 2026 — Progress correction 1.5.10 (132)

472 XCTest / zero failures (10.971 s) plus 10 Swift Testing / zero failures
(0.067 s), strict recursive Swift lint and 13 metadata checks pass. Real native
build 25.00 s, compiler metadata generation and embedding build 2.11 s pass;
unsigned app/widget inspection verifies 1.5.10 (132) and existing capabilities.
No schema/format/SDK/dependency changes. Independent review identified alias-slot
metadata loss and whole-program picker save hazards; a narrow transactional
selection and regressions preserve both goals/counts and sibling choices.

Standard USB helper exits 0/install+verification100%; direct postflight verifies
1.5.10(132), unchanged effective identity/signer/entitlements/exact certificate and
CMS-valid app/widget profiles. All 28 training tables have unchanged rows.
Physical spacing/menu/accessibility remains owner acceptance; see the ExecPlan.
Evidence: /tmp/reps132-{host-final,lint-final,metadata-final,build-final,
embedded-build,inspection,install}.log. No GitHub publication requested.

## 21 November 2026 — progressions 1.5.9 (131)

467 XCTest pass (10.18 s) plus 10 Swift Testing (0.066 s), strict recursive Swift
lint, 13 metadata checks and whitespace checks. Actual app/widget xtool build
15.02 s; compiler-derived App Intents metadata regenerated and embedded (2.24 s);
unsigned inspection verifies 1.5.9 (131) and existing capabilities.

Standard device-run.sh exits 0, installation/verification 100%. USB postflight
verifies 131 with unchanged effective identity, signer, entitlement dictionary and
exact existing certificate. CMS-verified app/widget profiles expire 28 November.
Remote CoreDevice launch returned code 10002; the owner opened the app manually.
Subsequent training-only readback verifies schema 22, one completed merge, one
on-device recovery copy, six L-sit and one V-sit occurrences, and byte-equivalent
SQLite rows in all preexisting workout/session/set/rest/decision/goal tables.

Recovery is also retained under ignored outputs/recovery/2026-11-21-exercise-variants/.
The optional real-copy host test uses REPS_VARIANT_COPY_TEST; ordinary test runs
skip it unless a training-only fixture is explicitly supplied. Evidence is in
/tmp/reps-variants-{host-verified,lint-verified,metadata-verified,install}.log and
/tmp/reps-variants-{preflight,postflight,device-verification}.json.
No SDK/cache/certificate replacement, uninstall, GitHub push or public release.
Physical menus, chart interaction, Dynamic Type and VoiceOver await owner review.

Shared exercise order follow-up1.5.8(130):447XCTest +10SwiftTesting pass, strict
lint and13metadata checks pass. Native build26.42s +compiler-derived metadata
embedding2.69s and unsigned app/widget inspection pass. Independent code review
finds no actionable issue. No schema, transfer-format, crypto or permission change.
Initial preflight had no connected Apple USB device; delivery resumed once the
owner reconnected it. Standard device-run.sh exits0 with installation/verification
100%. Direct postflight verifies130with the same identity, signer, entitlements and
cached certificate. Native Edit/Done/drag/VoiceOver remain owner acceptance. See
exec-plans/2026-11-06-exercise-order.md and /tmp/reps130-*.log.

Current6November2026:1.5.7(129) is installed and directly verified with unchanged
effective identity, signer, entitlements and exact cached signing certificate.444
XCTest +10SwiftTesting pass, as do13metadata checks, strict lint and unsigned
app/widget inspection. Native129build10.47s +metadata embedding2.43s pass. The
generated-image native probe first reproduced a grayscale vertical inversion on128;
129removes the redundant bitmap CTM flip and passes the exact asymmetric orientation,
similarity registration/shared crop, blank rejection and encrypted metadata tests.
Report token:timeline-stencil-129-final-20261106. No personal images or automatic
camera shutter used. Real camera/mirroring/UI remain physical owner checks.

Standard USB helper delivered128successfully;129classic transfers stalled before
replacement. Read-only diagnostics found a lost usbmuxd device and then a persistent
iOS install coordinator. No daemon restart, app uninstall, data deletion, certificate
or profile replacement. After owner full power-cycle, the already-signed verified
129IPA installed through the existing streaming client. App/widget CMS profiles are
valid >24h with the same certificate. Direct final inventory confirms129. Full
evidence and remaining checks:exec-plans/2026-11-06-archives-stencil-progression.md.

2 November 2026: source implementation and independent security review completed; 419 existing XCTest cases plus 8 Swift Testing backup cases pass, with strict lint, 13 metadata checks, actual xtool compilation, compiler-derived App Intent metadata and unsigned bundle inspection. Native backup proof compiles but has not run.

Connected iPhone preflight: installed1.5.3(122), matching existing signer/certificate valid beyond24h. Standard device-run.sh stops at Apple profile creation with409 ENTITY_ERROR: “There are no current IOS devices on this team matching the provided device IDs.” Read-only xtool ds devices list succeeds with an empty inventory. No certificate/profile was revoked or replaced. Postflight confirms122 remains with the same signer and entitlements. The synthetic request marker is removed, so the old app opens normally. Do not retry provisioning without resolving the registration issue under AGENTS.md; no native-runtime/Files/Face ID acceptance claim or public release.

# Build and distribute Reps on Linux

Local follow-up1.5.3(122): complete the movie index within the encrypted stream to preserve independently cropped ends without reencoding.419host tests,13metadata checks, strict lint, native build/metadata/bundle inspection and independent review pass. Installed iPhone122passes all four native cropped fixtures with2ms duration agreement and exact first/middle/last-frame hashes, plus the full encrypted video probe. The owner confirms both new original videos import successfully; public release remains120. See [the current plan](exec-plans/2026-10-25-trimmed-video-tail.md).

Published version consolidation: the original-file video-import correction is version1.5.3(120). Intermediate1.5.4–1.5.7 names below record local diagnostic builds; they are not separate published changes.

25 October — edited-video mapping 1.5.7 (119):116's session-bound attempt was insufficient. Native117/118 reproduce the missing MP4 edit list.119 restores visible selection metadata before encryption without changing compressed fragments. Full strict lint,416host tests,13metadata checks, native build/compiler metadata/unsigned inspection pass. Independent review finds no blocker. Both cropped synthetic fixtures (including B-frames) pass exact-frame/duration checks on iPhone119, together with the full encrypted native probe. Normal USB delivery/postflight verifies119 with unchanged identity/signer/entitlements and provisioning-cache hashes. The owner confirms the original Photos-trimmed video imports successfully. [Evidence and delivery](exec-plans/2026-10-25-trimmed-video-timeline.md).

25 October — detailed in-app import errors 1.5.5: 411 host tests, 13 metadata/style checks, strict Swift lint, native builds and compiler metadata/unsigned bundle inspection pass. Standard USB helper exits 0/install+verification100%; direct postflight confirms final 114 with unchanged effective identity/signer/entitlements and provisioning-cache hashes. [Delivery evidence and physical validation limits](exec-plans/2026-10-25-visible-video-errors.md).

25 October follow-up: diagnostic builds 110/111 localize the original-file failure to post-remux duration validation (guard 74). Candidate 1.5.4 (112) requests precise source/playback timing without relaxing validation. Changed-file strict lint, 13 metadata tests, native build/metadata/inspection and normal USB delivery pass; direct postflight confirms 112 and unchanged identity/signer/entitlements and provisioning-cache hashes. Synthetic probe launch is blocked by an unavailable CoreDevice service (no mounted developer image); original-file acceptance remains pending. [Investigation](exec-plans/2026-10-25-video-duration-validation.md).

25 October: 1.5.3 (109) video-import alert correction passes strict lint, 409 host tests, 13 metadata checks, native builds, regenerated App Intents metadata and unsigned bundle inspection. First USB attempt stopped at Apple provisioning `409 ENTITY_ERROR`; after the user reconnected the iPhone, the normal helper succeeded with install/verification 100% and exit 0. Direct postflight confirms 1.5.3 (109), unchanged effective identity/signer/entitlements and byte-identical provisioning cache. No certificate/profile workaround, push or release. [Evidence and remaining work](exec-plans/2026-10-25-video-import-crash.md).

Reps uses Swift Package Manager and xtool. The main product is `Reps`, its embedded extension is `RepsRestWidget`, and `xtool.yml` describes both bundles. There is no primary Xcode project.

## Requirements

- Linux x86-64 with Swift 6.4.
- An Apple SDK registered with xtool (the release environment uses iPhoneOS SDK 27.1).
- xtool, with the existing environment pinned to commit `f0a1f90efdbb0dc023e276ff529da92618da7a87`.
- Python 3, system SQLite, and `swift format`.
- The configured Linux `actool` and `appintentsmeta.py` tools from the local `omarchy-apple-dev` environment. The helper scripts currently resolve them beneath `~/omarchy-apple-dev/tools/`.

Apple SDKs, toolchains, credentials, and development profiles are not included in this repository. The release scripts never install or replace them.

## Verify and build an unsigned Release IPA

```sh
bash scripts/release-local.sh
```

This runs:

1. Host tests, Swift lint, and metadata regression tests.
2. Layered app-icon compilation with the installed Linux `actool`.
3. An optimized `xtool dev build --configuration release`.
4. App Intents metadata extraction from that Release compilation.
5. A second Release build to embed those metadata resources.
6. Inspection of the real unsigned app and widget.
7. IPA packaging with `xtool dev build --configuration release --ipa`.
8. IPA inspection.

Outputs:

```text
dist/Reps-<version>.ipa
```

The IPA has the standard `Payload/Reps.app` layout with its embedded WidgetKit extension. It contains no private developer certificate, provisioning profile, or user database. It must be signed by the recipient before installation; it is not an App Store or universally installable enterprise package.

The build script does not authenticate with Apple, sign, install, publish, or modify developer certificates.

## Fast local development

After the SDK and tools are already configured:

```sh
swift test --package-path Tests/Host
swift format lint --strict --recursive Package.swift Sources Tests/Host/Package.swift Tests/Host/Tests
python3 scripts/build-app-icon.py
mkdir -p .build/live-metadata/{app,widget}/Metadata.appintents
xtool dev build
python3 scripts/build-live-metadata.py
xtool dev build
python3 scripts/verify-foundation.py
python3 -m unittest discover -s Tests/Metadata -v
```

Keep `.build`, xtool, and toolchain caches for incremental builds. On a fresh checkout, create the two empty metadata directories before the first build. These bootstrap directories are replaced with real compiler-derived metadata before the second build and mandatory bundle inspection. The release script handles this automatically. Use `--configuration release` for metadata after a Release build.

## USB installation for the app owner

Signing and USB installation are separate from public IPA production:

```sh
~/omarchy-apple-dev/device-run.sh
```

This uses the existing Apple authentication, checks the connected iPhone, and runs xtool's development deployment. The configured bundle ID remains `com.raaaton.sport`; xtool may apply its existing team prefix during free provisioning. Confirm the installed identity and certificate before replacing the app.

Stop on unexpected signing/provisioning errors. Do not revoke or replace a certificate to repair a build. A successful build is not a successful device test.

## GitHub Releases

The public distribution is built locally rather than on a macOS Actions runner. After verifying the source commit and IPA, publish a versioned tag with release notes and attach only the public IPA. Do not generate or publish a separate checksum file for future releases. Never upload a development-signed IPA containing personal profiles or credentials.

After upload, download the release asset and compare its SHA-256 with the local artifact. GitHub Actions is not required to generate the current release.

## Reproducibility limits

The source and packaging steps are versioned. The SDK and configured Linux Apple tooling are external prerequisites. This is a documented local build, not a claim that a clean generic Linux host can compile iOS apps without those tools, nor a claim of byte-for-byte reproducible builds.

## Device registration conflict

If profile creation fails with Apple409 ENTITY_ERROR, “There are no current IOS devices on this team matching the provided device IDs,” first inspect authentication/team selection and `xtool ds devices list`. The installed xtool revision ignores any409 during its preliminary device registration, so a later provisioning error can mask that earlier failure. Do not infer a certificate problem or reset authentication. In the18October incident, two read-only device queries returned no devices; an isolated registration of the physically connected iPhone returned201 Created, after which normal device-run.sh provisioning/install succeeded with the existing certificate. The original reason for Apple's empty device inventory was not established. Preserve certificates and stop if the isolated request returns a new error requiring a different account operation.

October18 local1.0.3(60): full196host tests,6metadata tests, strict lint and unsigned app/widget inspection pass. xtool21.94s plus metadata packaging2.09s. Standard USB delivery, same configured/effective identities and certificate; publication pending device review.

Correction61: training schema9 additive goal-decision markers; full199host tests,6metadata tests, strict lint and unsigned61inspection succeed. xtool21.05s then metadata packaging2.05s. Same-identity USB delivery underway; no publication.

Release1.0.3(61) prepared locally: scripts/release-local.sh exits0 with199host tests,6metadata, strictlint, optimized build61.96s and unsigned IPA inspection passed. No personal profiles/signatures/data and no checksum attachment. Publication authorized by user after installed61.

Publication1.0.3 verified: public Release has onlyReps-1.0.3.ipa. Downloaded asset matches local Release build byte-for-byte and passes unsigned app/widget inspection again. Tagv1.0.3 points to sourcea685dbb; later verification documentation does not change the executable.

Local1.0.4(62) :203tests métier,6metadata, strictlint, compilation xtool et inspection unsigned réussis. Time Sensitive Notifications nécessite la capacité Apple réservée ADP/ADEP (colonne gratuite vide dans https://developer.apple.com/help/account/reference/supported-capabilities-ios/ vérifiée18octobre). Aucun changement entitlement/provisioning pour cette demande ; ne pas simplement ajouter le flag en prétendant que cela fonctionne.

Release1.0.4(63) : scripts/release-local.sh code0 avec204tests métier/6metadata/strictlint, build Release local optimisé, métadonnées compilateur intégrées et IPA unsigned inspectée. Publication autorisée après réception réelle de la notification de test sur iPhone. Aucune signature/installation ni modification de certificat pour produire cet asset.

Publication1.0.4vérifiée : asset uniqueReps-1.0.4.ipa retéléchargé, identique octet pour octet et inspection unsigned réussie ; tag pointec58b94a. Le commit de compte rendu ne change pas le binaire.

Local1.0.5(64) : migration SQLite10 normalise workout_sets.duration_ms au100ms le plus proche ; triggers insert/update couvrent tous les chemins. Minimum positif100ms, aucun changement de timestamp, repos, capacités ou signature.

Release1.0.5(65) : scripts/release-local.sh code0 avec208tests métier/6metadata/strictlint, compilation xtool optimisée et métadonnées intégrées, IPA unsigned inspectée sans profil/signature/donnée utilisateur. Publication autorisée par ok push après65.

Publication1.0.5vérifiée : tagv1.0.5sur2061397, uniqueassetIPA retéléchargé identique et inspecté unsigned. Le compte rendu documentaire ne change pas le binaire.


Local1.0.6(66) : séries et objectifs par affectation de workout, schéma11 ; JSONv2 avec lecture v1.219tests métier passent, strictlint propre,6metadata et inspection unsigned réussis ; xtool initial28.77s, intégration finale15.22s. Préflight : version65 présente sous la même identité, profils CMS app/widget valides et même certificat existant valable plus de24h. Installation USB en cours ; aucune publication GitHub.

Livraison1.0.6(66) confirmée : device-run.sh code0, installation/vérification100%, postflight direct version66/identité unique inchangée/certificat exact inchangé/profils CMS app-widget valides et capacités conservées.219tests métier/6metadata/lint/build/inspection réussis. Attente du retour iPhone ; aucun push/release.

Build67 livrée : device-run.sh code0, installation/vérification100%. Postflight direct confirme un seul Reps1.0.6(67), même identité effective, certificat exact inchangé, profils CMS app/widget valides et mêmes capacités.219tests métier/6metadata/lint strict/xtool15.89s puis2.90s/inspection réussis, revue ciblée sans défaut concret. Rendu menu/Custom/grands textes/VoiceOver à confirmer sur iPhone. Aucun commit/push/release.


19 octobre — 1.1.0 (68) : Body Weight dans Progress, mesures journalières en grammes entiers, graphique Swift Charts et historique modifiable ; rappel hebdomadaire opt-in dans Notifications. Périodes partagées 3 Months / 6 Months / 1 Year sur tous les graphiques. Migration SQLite 12, archives JSON v3 ; anciens JSON/CSV conservent les pesées et leur rappel. 242 tests hôte, 6 metadata, lint strict et inspection unsigned réussis ; xtool final 51,39 s puis intégration metadata 3,95 s. Revue indépendante incluant les HIG, deux défauts corrigés et recontrôlés. Installation USB réussie (device-run.sh code 0, installation et vérification à 100 %). Postflight direct : un seul Reps 1.1.0 (68), même identité effective, certificat exact inchangé, profils CMS app/widget valides et capacités conservées. Recette visuelle et notifications sur iPhone attendue. Aucun push/release. [ExecPlan](exec-plans/2026-10-19-body-weight.md).


Build 69 — Progress affiche l'objectif exact de la séance principale pour chaque exercice, choisi selon le volume cible total. Priorité explicite aux objectifs de répétitions lestés ; à vide, somme des répétitions ; isométrique, séries × durée. Six tests de sélection observés rouges puis verts ; suite complète 248/0 échec, lint strict, 6 metadata, revue indépendante ciblée sans défaut concret, xtool 63,67 s puis intégration metadata 5,49 s et inspection unsigned réussis. Préflight : un seul Reps 1.1.0 (68), même identité effective et certificat existant encore valide. Installation USB réussie (code 0, installation/vérification à 100 %). Postflight : un seul Reps 1.1.0 (69), même identité effective et certificat exact inchangé, profils CMS app/widget valides et capacités conservées ; aucun commit/push/release. Rendu/grands textes/VoiceOver à vérifier sur iPhone.


Build70 — Une modification d'exercice acceptée adapte automatiquement les objectifs futurs de tous ses workouts ; migration13 transactionnelle des anciens objectifs désynchronisés et normalisation de l'aperçu JSON. Composition de lest conservée exactement : indisponibilité toujours à valider. Progress affiche Review needed si un objectif assigné nécessite une vérification. Séances actives/historique inchangés. 257 tests hôte/0 échec, 6 metadata, lint strict et inspection unsigned réussis ; xtool61,12 s puis intégration metadata4,90 s. Revue indépendante ciblée sans défaut concret. Préflight : version69, identité unique et certificat existant inchangés. Installation USB70 réussie (code 0, installation/vérification 100 %). Postflight : un seul Reps1.1.0(70), identité effective et certificat exact inchangés, profils CMS app/widget valides et capacités conservées. Recette physique en attente ; aucune publication GitHub. [ExecPlan](exec-plans/2026-10-19-goal-review.md).


20 October — build71: per-set chart projection and global latest-exercise goals, schema14 with once-only baseline refresh and captured load decisions; JSONv4 preserves actual per-set duration targets.270host tests/zero failures,6metadata, strictlint, xtool14.89s plus metadata embedding2.61s and unsigned inspection pass. Independent review corrections verified. Preflight: one installedReps1.1.0(70), same effective identity, exact existing certificate valid>24h and app/widget CMS profiles verified; capabilities unchanged. Authorized USB update in progress; no GitHub publication.

Build71 USB delivery confirmed: device-run.sh code0, installation/verification100%, direct postflight oneReps1.1.0(71), same effective identity/exact certificate, app/widget CMS profiles valid and capabilities identical. Physical chart/goal feedback pending; no commit/push/release.


20October build72: ceiling-average learned targets and mixed-load baseline correction, schema15one-time refresh; JSONv4 unchanged.275host tests/6metadata/strictlint, xtool28.68s + embedding2.37s, unsigned inspection and independent review pass. Preflight confirms oneReps71, same effective identity/exact cached certificate valid>24h, valid app/widget CMS profiles and normal unchanged capabilities. Authorized USB installation in progress; no GitHub publication.

Delivery blocked before installation: usbmuxd crashed withSIGABRT (`free(): invalid pointer`) while the phone remains visible inlsusb. xtool finished compilation2.39s, then waited for the device; the waiting attempt was stopped gracefully. No provisioning/signature error was reported, no certificate changed. Direct diagnostic confirms usbmuxd.service failed(core-dump); `sudo -n systemctl restart usbmuxd` returned `sudo: a password is required`. User must run `sudo systemctl restart usbmuxd`, then resume the standard USB delivery/postflight. Device last confirmedReps71; do not claim72installed.

Build72 delivery confirmed after user restartedusbmuxd: standard device-run.sh code0, installation/verification100%, oneReps1.1.0(72) under same effective identity. Exact existing certificate and app/widget CMS profiles validated, capabilities unchanged.275host tests/6metadata/lint/build/inspection/review remain the local verification evidence; physical goals/screens await user feedback. No push/release.


21 October — local1.1.0(73): global stretching preference, schema16/JSONv5. 281 host tests/zero failures, strict lint and6metadata pass; xtool16.90s then metadata embedding2.52s and unsigned app/widget inspection pass. Initial iOS compiler assertion was triggered by an unqualified error-state assignment inside catch; self.error resolves it, no toolchain change. Existing signing certificate checked locally (>24h validity) and present in Apple read-only certificate list. Installed72 identity confirmed before delivery. USB result and physical-review status recorded below.


USB delivery confirmed: device-run.sh exited0 (final rebuild7.43s), install/verification100%. Direct device postflight confirms one Reps1.1.0(73), same effective identity, exact cached signing certificate unchanged, app/widget CMS profiles valid and ordinary entitlements retained (no App Group/push). Physical toggle/flow review awaits the user; no GitHub push or release.


Build74: removed only the description beneath Stretching at the user’s request. Strict lint/6metadata, xtool10.99s+2.47s, unsigned inspection and USB install (code0, verification100%) pass. Device postflight confirms74, same identity/certificate and valid app/widget CMS profiles with retained capabilities. Physical rendering awaits user review.
## Audit corrections — build 75, 22 October 2026

290 host tests/zero failures (6.573 s), strict Swift lint, six App Intents metadata tests and actual unsigned app/widget inspection pass. Final reviewed xtool compilation 11.20 s, followed by regenerated compiler metadata and embedding. No SDK/dependency/cache reset. Preflight confirms one installed Reps 1.1.0 (74), its signer matches the existing cached certificate, valid over 24 hours. USB deployment/postflight results are recorded in `exec-plans/2026-10-22-audit-corrections.md`; compilation alone does not validate iPhone behavior.

## Selective revert — build 76

Only the three user-selected audit changes are reverted to fetched GitHub1.1.0 source behavior. Schema16/JSONv5 stay compatible; no database downgrade and no personal-data rewrite. 284 host tests/zero failures, strict lint, six metadata, real xtool22.93s and unsigned app/widget inspection pass. Delivery evidence is tracked in exec-plans/2026-10-22-selective-audit-revert.md. USB delivery now confirmed after transient lock/disconnection: device-run.sh code0, final rebuild2.40s, installation/verification100%. Direct postflight confirms one Reps1.1.0(76), unchanged identity/signer/exact certificate/entitlements and valid installed app/widget CMS profiles. Physical feedback pending; no GitHub publication.

## Skills 1.2.0 — build 78

The Skills milestone remains SwiftPM/xtool with no added dependency, entitlement or bundle identifier change. Training schema advances from16 to17 and JSON archive from5 to6. Preserve existing state and caches. Use the normal metadata regeneration, bundle inspection and device-run.sh workflow. No rollback to schema16 is part of this delivery. Device verification remains required; no public release is implied.

Delivery 23 October: Reps **1.2.0 (78)** installed successfully using `device-run.sh` after an iPhone reboot resolved two stalled transfers. Direct installed-app postflight confirms one Reps app, unchanged effective identity, signer and entitlements, and validated profile. Physical Skills interaction review is pending. Evidence: `/tmp/reps-skills-120-install-reboot.log`, `/tmp/reps-skills-120-postflight.json`. No push or public release.

## Skills follow-up — 1.2.0 (80)

328 host tests pass; nine metadata/style checks and strict Swift lint pass. Real xtool build and final bundle inspection confirm 1.2.0(80) for both app and widget. No identity/capability/dependency change. Metadata regenerated and embedded. The automatic installation reviewer initially mistook the currently installed79 preflight for the new artifact; explicit source/app/widget plist80 checks resolved the rejection, and the normal helper was then approved and completed installation/verification100%, code0. Final installed-app postflight is tracked in exec-plans/2026-10-23-skills-interface-polish.md.

## Skills Kavi flow — 1.2.0 (81)

331 host tests, nine metadata/style checks and strict lint pass. Final real xtool build completes in9.72s; bundle inspection verifies app/widget1.2.0(81). Provider PNGs are processed by the existing SwiftPM resources configuration. No dependency, schema, entitlement or identity change. The iPhone preflight reports1.2.0(80), which is intentionally updated to81. USB postflight and physical-review status are recorded in the active Skills interface ExecPlan.

USB delivery succeeds; direct postflight verifies one installed Reps1.2.0(81), unchanged identity/signer/entitlements and ProfileValidatedtrue. Physical interaction feedback is pending. Evidence: /tmp/reps-skills-kavi-followup/postflight.json.

## Version correction — 1.2.1 (82)

Latest corrective delivery receives patch1.2.1 and independent build82. App/widget source and packaged plists agree. Fresh strict lint, nine metadata/style checks, real xtool compilation and bundle inspection pass; App Intents metadata regenerated and embedded. Functional Swift sources are unchanged since the331-test build81 verification, so host domain tests were not repeated for metadata-only changes. Version policy is now recorded in AGENTS.md; major increments require explicit user approval. USB evidence: /tmp/reps-version-121/.

Installed-app postflight confirms exactly one Reps1.2.1(82), unchanged identity/signer/entitlements and validated profile. USB helper exits0. No GitHub publication.

## Skills physical corrections — 1.2.2 (83)

332 host tests/zero failures, nine metadata/style checks, strict lint, real xtool compilation (11.31s) and final app/widget inspection pass. Metadata regenerated and embedded. Neutral toolbar styling, direct UIImage provider-logo loading, original destructive-symbol ink and independent achievement statuses are corrected. Prompt now requests actual video research. App/widget/plist inspector all target1.2.2(83); installed preflight is1.2.1(82). Device delivery logs and pending ChatGPT-response reproduction are in the active Skills interface ExecPlan. Evidence folder: /tmp/reps-skills-123/.

Build83 USB delivery is pending: usbmuxd failed while the phone remained present. Restart requires the user's sudo password; user asked to restart the service. Stalled installer interrupted with SIGINT. No claim of installed83; last confirmed is1.2.1(82).

Build83 delivery resumed after the user restarted usbmuxd. Includes the ChatGPT formatting correction,334 passing host tests, nine metadata/style checks, strict lint, real build12.41s and final inspection. Direct postflight confirms one installedReps1.2.2(83), unchanged identity/signer/entitlements and validated profile. Evidence: /tmp/reps-skills-123/install-resume.log and postflight.json. Physical acceptance pending; no GitHub publication.

## Accent content labels — 1.2.3 (85)

Shared native LabelStyle scopes accent symbols to tab navigation content, preserving native tabs, standalone icons and semantic destructive/prominent contrast. Nine metadata/style checks, strict lint, actual xtool build without warnings and final app/widget inspection pass; App Intents metadata regenerated/embedded. After intermediate84, final85 places the style on enclosing NavigationStacks for pushed/modal inheritance. USB helper exits0, install/verification100%; direct inventory verifies one installed1.2.3(85), same identity/signer/entitlements and validated profile. Domain suite not repeated for a visual-only change. Physical appearance acceptance pending; no push/release. Evidence: /tmp/reps-accent-labels-84/.

## Skills native menu symbols — 1.2.4 (86)

Visual-only correction based on iPhone feedback: ordinary native Skills menu entries use original UIKit SF Symbol images precolored with adaptive accent. Existing white menu triggers and confirmed red destructive entries unchanged. Nine metadata/style checks, strict lint and real xtool build without warnings pass; metadata regenerated/embedded and app/widget1.2.4(86) bundle inspection passes. Preflight confirms1.2.3(85); USB delivery and postflight tracked in the accent-labels ExecPlan. No domain suite rerun for visual-only changes. Evidence: /tmp/reps-menu-icons-86/.

USB delivery complete: exactly one installedReps1.2.4(86), unchanged identity/signer/entitlements and validated profile. Native menu rendering awaits physical feedback. No push/release.

## Consistency photo activity — 1.2.5 (87)

345 host tests/zero failures (7.291s), strict Swift lint, nine metadata/style checks and unsigned app/widget inspection pass. Actual xtool build25.46s followed by metadata regeneration and embedding2.17s, no build warnings/errors. The restricted sandbox blocks SwiftPM's wakeup socket and xtool cache writes; necessary builds/tests run through automatic escalation with existing caches retained. Preflight confirms one installed1.2.4(86), expected effective identity and capabilities, the existing certificate valid >24h, and valid CMS-verified app/widget profiles using that certificate. Standard USB delivery/postflight tracked in the [ExecPlan](exec-plans/2026-10-24-attendance-photo-activity.md). No dependency, SDK, identity or capability change. No public IPA Release requested.

USB delivery confirmed: device-run.sh exits0; installation/verification100%. Direct postflight verifies one Reps1.2.5(87), unchanged identity/signer/entitlements/exact existing certificate and valid CMS-verified app/widget profiles. Physical calendar, Face ID and media-viewing acceptance remains pending. No public IPA Release.

## White photo-day camera — 1.2.6 (88)

User-requested white camera.fill in Consistency, including completed dates. Visual-only retouch, separate versioned commit before the streak feature. Strict lint, nine metadata/style checks, real xtool build, regenerated/embedded App Intents metadata and unsigned app/widget inspection pass. Standard USB delivery tracked in the photo-activity ExecPlan; no new domain tests or private-data access. Physical rendering remains user validation.

## Current workout streak — 1.2.7(89)

355host tests/zero failures7.604s, strict Swift lint, nine metadata/style checks, independent code review and unsigned app/widget inspection pass. Actual xtool23.94s plus metadata regeneration/embedding2.33s; no compilation warnings/errors. Source plists and inspection agree on1.2.7(89). Preflight is the directly verified installed1.2.6(88), same effective identity/signer/exact cached certificate/capabilities and valid CMS-verified app/widget profiles. Normal USB delivery is in progress. No schema/archive, dependency, SDK, permission or capability change. Physical summary/picker rendering is not established by these checks.

Streak89delivery confirmed: device-run.sh exits0, installation/verification100%; direct postflight verifies one Reps1.2.7(89), unchanged identity/signer/entitlements/exact certificate and valid CMS-verified app/widget profiles. Physical summary, native picker, relaunch preference and camera appearance await user review. Two dedicated local commits requested; no new push/public Release.

## Direct streak-unit menu —1.2.8(90)

Strict Swift lint, nine metadata/style checks, actual xtool11.79s plus compiler-metadata embedding2.29s, and unsigned app/widget inspection pass without build warnings/errors. Only UI placement and version metadata change; the last full355-test suite remains89's calculation evidence. Preflight directly confirms one installed1.2.7(89), expected identity/capabilities and existing certificate valid>24h, matching valid CMS-verified app/widget profiles. Normal USB90delivery in progress; no source push or public IPA Release.

Direct-menu90delivery confirmed: device-run.sh exits0; installation/verification100%. Direct postflight verifies exactly one Reps1.2.8(90), identical effective identity/signer/entitlements/exact cached certificate and valid CMS-verified app/widget profiles. Existing selection preserved by the same preference key. Physical interaction remains user review. Final lint/metadata/build/inspection pass. Dedicated local corrective commit follows; no push/public Release. Evidence:/tmp/reps-streak-menu-*.

## Private movement videos —1.3.0(92)

370host tests pass (8.68s),9metadata/style checks pass, strict Swift lint and diff whitespace checks pass. Final actual xtool build9.80s plus real App Intents metadata regeneration/embedding and unsigned app/widget inspection pass without warnings. Same privacy permissions/capabilities; Face ID purpose now explicitly includes videos.

Restricted-import prototype91was independently reviewed and installed; direct postflight verified same identity/exact certificate/capabilities and valid CMS app/widget profiles. Its isolated native synthetic probe passed AES-GCM tamper/reorder rejection, two encrypted players, seek, slow playback and session revocation. Report readback checked unique run token/build, reading no personal media or databases.

First USB attempt stalled after usbmuxd SIGABRT; the user restarted that system service after sudo required their password. No provisioning/signing error or certificate repair occurred. Normal helper retry installed91. Final92normal helper exits0, installation/verification100%; direct postflight confirms exactly one1.3.0(92), same effective identity/signer/exact existing certificate/entitlements and valid CMS app/widget profiles. Physical Photos import, Face ID/UI/preview/accessibility acceptance remains pending. No push or public Release. Evidence:/tmp/reps-vault-video-* and /tmp/reps-video-*.

## Private video corrections —1.3.1(97)

373host tests/zero failures,9metadata/style checks, strict Swift lint and unsigned app/widget inspection pass. Current SDK, dependencies, identities and capabilities retained. Native prototypes95/96installed with unchanged identity/exact certificate/entitlements and valid CMS app/widget profiles; synthetic reports verify no-audio passthrough from provider/encrypted assets, actual paired transport and provider capability capture. Final97adds broader transport/interruption/rotation cases and the5000-clip replacement fix. Normal USB delivery and direct postflight remain tracked in the active corrective ExecPlan. Physical sensitive-content intervention/Home gesture/privacy behavior still requires user validation; builds/probes cannot establish that path.

Final97normal USB helper exits0; install/verification100%. Direct postflight verifies exactly one Reps1.3.1(97), unchanged effective identity/signer/exact certificate/entitlements and valid CMS app/widget profiles. Native97synthetic probe PASS additionally verifies rotated video-only candidate properties,0.25×alignment, common end, independent concurrent playback and inactive→active transport cancellation. Report checks unique token and build. No private media read or GitHub publication. Physical sensitive-content warning/navigation/gesture acceptance remains pending.

## Added-weight spacing —1.3.2(98)

378host tests/zero failures7.869s, strict Swift lint,9metadata/style checks and unsigned app/widget inspection pass. xtool13.12s plus regenerated metadata embedding2.15s, no warnings/errors. No schema, dependency, permission or capability changes. Preflight confirms one installed1.3.1(97), expected identity and exact existing certificate valid>24h, with verified CMS app/widget profiles. Normal USB installation and postflight tracked in exec-plans/2026-10-24-load-spacing.md. No GitHub publication.

USB98delivery confirmed: helper exits0, install/verification100%; direct postflight verifies exactly one Reps1.3.2(98), identical effective identity/signer/exact certificate/entitlements and valid CMS app/widget profiles. Physical list/picker acceptance remains pending. No GitHub publication.


## Reps rename —1.3.3(99)

App/widget display names and executables are Reps/RepsRestWidget, project/product/icon/source paths use Reps, and the real project directory is iOS/Reps. Internal system-serialized modules and installed bundle identifiers stay compatible.378host tests,13metadata/style/branding tests, strict lint, real xtool builds/icon/compiler-metadata generation and unsigned app/widget inspection pass. Independent security review confirms exact crypto/persistence invariants. Normal USB99helper exits0, install/verification100%; installed app reports Reps and the same effective identity/exact certificate/entitlements with valid CMS app/widget profiles. Isolated synthetic video probe99PASS and normal interface restored. Rebuild/inspection from moved path also pass. GitHub rename and final source publication tracked in the rename ExecPlan. Physical Face ID/UI feedback pending.

Relocation verification: the normal host command initially exposed a duplicate Clang module through the old/new path aliases. The entire old host cache is retained at .build/host-before-reps-directory-rename; regenerated host outputs pass378tests/zero failures7.878s. Native post-move build39.14s emitted only retained stale-cache path warnings; following metadata embedding2.36s and final app/widget inspection pass.13metadata/branding/compatibility tests and strict lint pass. No SDK/cache deletion or certificate change.

## Portrait and quantities —1.4.0(100)

385host tests/zero failures9.209s,13metadata/style/branding checks, strict Swift lint and whitespace checks pass. Real xtool build24.51s plus compiler App Intents regeneration/embedding2.66s and unsigned app/widget inspection pass without build warnings/errors. Inspector checks the final plist allows portrait only; app delegate supplies the same global mask. Independent code review approved with no actionable defects.

Fresh USB preflight directly confirms one installed Reps1.3.3(99), same expected effective identity/capabilities, exact existing signing certificate valid>24h, and CMS-verified valid app/widget profiles. Standard USB delivery/postflight tracked in the [ExecPlan](exec-plans/2026-10-24-portrait-weight-quantities.md). No GitHub push/public release authorized.

USB delivery confirmed: device-run.sh exits0, install/verification100%. Direct postflight validates exactly one Reps1.4.0(100), identical effective bundle identity/signer/exact cached certificate/entitlements, and valid CMS-verified app/widget profiles. Actual rotation, quantity editor/layout/accessibility and personal-data review remain physical user checks. No GitHub push/public release.

## Minimum physical objects —1.4.1(101)

394host tests/zero failures10.555s,13metadata/style/branding checks, strict Swift lint and whitespace checks pass. Real xtool32.46s plus compiler metadata regeneration/embedding2.84s and unsigned app/widget inspection pass without compiler warnings/errors; portrait-only plist verified. Independent reviewer approves DP/cap, exact feasibility validation, picker/UI and snapshot/goal preservation with no actionable findings. Fresh USB preflight validates one installed1.4.0(100), exact existing certificate valid>24h and CMS-verified app/widget profiles under the same identity/capabilities. Standard delivery/postflight tracked in the [ExecPlan](exec-plans/2026-10-24-minimal-weight-objects.md). No GitHub publication.

USB delivery confirmed: standard device-run.sh exits0, install/verification100%, final incremental build3.25s. Direct postflight validates exactly one Reps1.4.1(101), identical effective bundle identity/signer/exact cached certificate/entitlements and valid CMS-verified app/widget profiles. Physical minimum-object list/cap/previous-selection/portrait review remains user feedback. No GitHub push or public release.

## Object-first choices and maximum preference — 1.5.0 (102)

402 host tests pass (9.804 s), strict Swift lint and 13 metadata/style/branding checks pass. Real xtool build 45.18 s plus metadata extraction/embedding 2.85 s and unsigned app/widget inspection pass without warnings/errors; portrait-only plist retained. An initial Swift type-inference timeout in a chained tuple expression was resolved with an explicitly typed candidate array and a separate comparator; no behavior was relaxed. Final incremental native check additionally disables Cancel while saving, matching the existing editor.

Independent review approves policy ordering, propagation, persistence/migration/import compatibility, atomic rollback and snapshots. Fresh USB preflight validates exactly one installed Reps 1.4.1 (101), the same identity/capabilities and existing certificate valid over 24 h, with valid CMS-verified app/widget profiles. Delivery/postflight tracked in the [ExecPlan](exec-plans/2026-10-24-weight-object-priority-setting.md); no GitHub push or public release.

USB delivery confirmed: device-run.sh exits 0, install/verification 100%, final deployment rebuild 3.35 s. Direct postflight verifies exactly one Reps 1.5.0 (102), identical effective bundle identity/signer/exact existing certificate/entitlements and valid CMS-verified app/widget profiles. Final native checks after disabling Cancel during saving took 10.91 s + 2.71 s. Physical Maximum Objects editing/persistence, object-first near-weight choices and portrait remain user review. No GitHub push or public release.

## Approved 1.5.0 restoration and descriptions — build 104

The rejected direct-control edit was discarded before commit. Current domain and TrainingStore are byte-identical to approved 1.5.0 baseline bb590a3; only five explanatory footer removals plus build metadata differ. Visible version remains 1.5.0 per explicit user request. Swift lint, 13 metadata/style/branding tests, whitespace checks and targeted independent review pass. Native xtool 12.73 s plus compiler metadata embedding 3.77 s and unsigned app/widget portrait-only inspection pass without errors/warnings. No redundant domain tests for footer-only source changes.

Pending rejected delivery was interrupted gracefully with SIGINT; direct subsequent preflight verifies the phone still runs 1.5.0 (102), same identity/capabilities/exact existing certificate and valid CMS app/widget profiles. Normal build104delivery/postflight tracked in the [ExecPlan](exec-plans/2026-10-24-added-weight-description-cleanup.md). No push/public release.

Delivery blocked before replacement: usbmuxd crashed at 21:49:32 with SIGABRT / free(): invalid pointer; systemd reports failed(core-dump). Build104helper completed its incremental build (2.58 s) and waited without successful installation. sudo -n systemctl restart usbmuxd requires a password. Pending delivery interrupted gracefully with SIGINT. Last direct installed identity verification remains Reps1.5.0(102), not104. User next action: sudo systemctl restart usbmuxd, then resume normal helper and postflight. No certificate/profile changes, GitHub push or release.

Delivery resumed after the user restarted usbmuxd. Fresh preflight confirmed the same identity/certificate/capabilities and valid CMS app/widget profiles. Normal device-run.sh exits0, installation/verification100%, final rebuild2.88s. Direct postflight verifies exactly one Reps1.5.0(104), unchanged effective identity/signer/exact cached certificate/entitlements and valid CMS-verified app/widget profiles. Source inspection, not device automation, verifies the original Maximum Objects modal and the five descriptions removed; physical UI review remains the user check. No GitHub push or public release.

## Editable backpack and release — 1.5.1 (107)

Grouped Backpack/Maximum Objects settings, editable bag kilograms and native icon-only Save controls. Seven new regressions first failed on the missing backpack API; the complete409-test suite and13metadata/style checks pass. Strict lint, real native app/widget builds, compiler metadata embedding and portrait-only unsigned bundle inspection pass. Independent review approved policy propagation, migration/import compatibility, snapshots and transactional safety.

Earlier build105was installed and independently verified with unchanged effective identity/signer/certificate/entitlements and CMS-valid app/widget profiles. A transient usbmuxd socket failure cleared on retry. Earlier1.6.0(106)was mistakenly published with excessive minor numbering; the user corrected this to patch1.5.1. Corrected107delivery and release verification are tracked in the [ExecPlan](exec-plans/2026-10-24-editable-backpack-release.md).

Future user push requests include the matching release. Only the verified unsigned IPA is attached, without checksum attachments, provisioning, credentials or user data. No cache deletion or force-push.

Completed delivery/publication: Reps1.5.1(107) is installed; direct app inventory and CMS postflight verify one Reps app, unchanged effective identity/signer/exact certificate/entitlements and valid app/widget profiles. Installed via xtool dev run --configuration release --usb (exit0, install/verification100%). Physical UI is still user review.

GitHub release https://github.com/raaaton/Reps/releases/tag/v1.5.1 is latest, with one unsigned Reps-1.5.1.ipa asset. Main and annotated tag initially point to exact built source81e92e6ee4d50a1ae51094a6f84ff02bbfdf0e41. Downloaded IPA is byte-identical, SHA256f83c98ddf9e592f0aa1f7be09ab21e90caea2fb717375bf7409077ab2072010d, and passes full unsigned/version107/portrait/app-widget inspection. No checksum attachment. The user explicitly authorized deletion of mistakenv1.6.0release/tag after automatic review required consent; both were deleted and remote tag absence/latest1.5.1were verified. Subsequent commits only record this delivery/publication evidence.

## Red deletion swipe backgrounds — 1.5.2 (108)

All15trailing-swipe deletion sites use explicit red tint:11native buttons and4instances of the existing red Skills helper. Includes workout history, recorded-workout exercise/set drafts, inventory, bodyweight, exercise/workout settings, archived results/Skills, private video rows and implicit skill-step/workout-assignment deletions. Keep onDelete/onMove for Edit mode, last-step protection, set-count cleanup, confirmation/busy states and existing full-swipe behavior.

Strict Swift lint,13metadata/style tests, complete native app/widget build and compiler metadata, portrait-only unsigned bundle inspection and whitespace checks pass. Normal device-run.sh delivery exits0, installation/verification100%; direct postflight confirms exactly one Reps1.5.2(108), unchanged effective identity/signer/exact cached certificate/entitlements and CMS-valid app/widget profiles. No domain logic/schema/security change; no redundant domain test run for the UI tint fix. Rendered red backgrounds in light/dark appearances and all actual swipes remain physical user review. Local commit only; no new GitHub push/release requested. Evidence:/tmp/reps-152-{lint,build,metadata,tests,inspection,install}.log and /tmp/reps-152-{preflight,postflight}.json.


### Delivery retry — 2 November 2026

User requests reinstall. The renewed standard USB attempt passes Apple registration/provisioning/signing, then encounters a transient `noDevice`. Read-only checks still find the same iPhone on122; a second standard attempt succeeds with installation/verification100%. Direct postflight verifies Reps1.5.4(123), same signer, byte-identical certificate and unchanged entitlement dictionary (`/tmp/reps-backup-postflight123.json`); helper exits0 (`/tmp/reps-backup-reinstall123-usb.log`). No certificate was replaced/revoked.

Remote developer launch is unavailable because no Tunneld is running; no daemon/system configuration was changed. The fixed `timeline-123-backup-` synthetic request is prepared in Caches, awaiting the owner opening Reps. Only synthetic report/readback will be used. Native crypto proof, measured timing, prepared-Keychain behavior and real Files/Face ID/media acceptance remain pending; successful installation does not establish them.


### Import memory candidate — 1.5.5 (126)

Native app/widget build, compiler metadata generation/embedding and unsigned inspection pass. Standard USB helper installs/verifies100%; direct device query confirms126 with unchanged signer/entitlements and exact cached certificate. Userspace developer launch works without Tunneld or daemon changes. Fresh-process physical synthetic32/500MiB imports pass at47/55MiB peak. No push/release; original import still awaits owner retest. Evidence and limitations: exec-plans/2026-11-02-backup-import-memory.md.


## Camera stencil — 1.5.6 (127)

Native build, compiler metadata regeneration/embedding and unsigned app/widget inspection pass; strict lint,436host tests and13metadata tests pass. NormalUSB helper installs/verifies100% with exit0. Direct postflight verifies127 and unchanged signer/entitlements/exact certificate. Retrieved native generated-image stencil proof and full synthetic backup regression pass. Normal app relaunched without probe arguments. Live camera/UI requires owner acceptance. Evidence: exec-plans/2026-11-02-photo-stencil.md.
