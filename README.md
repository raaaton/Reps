## Monochrome icon — 1.5.25 (147)

The [app icon](docs/images/app-icon.png) now matches the monochrome training screens.

## Training and settings — 1.5.24 (146)

Adjust rest before starting, review the equipment behind a goal and change a
single session’s load from preparation. Program and Notifications share workout
reminders. Body Weight and Notifications share the weekly weigh-in editor.
The rest screen shows the next set and lets you correct the last one.
[Scope and verification](docs/exec-plans/2026-12-22-training-flow.md)

## Monochrome controls — 1.5.23 (145)

Training controls, menus and Skills follow the system light or dark appearance.
In Progress, the weekly totals and History now share one continuous section.

## Training screen refresh — 1.5.22 (144)

Today highlights the scheduled workout. Program numbers the weekly sessions.
Larger timers, a high-contrast active set and monochrome charts make training
values easier to find. The same workout actions and progression rules apply.
[Scope and verification](docs/exec-plans/2026-12-22-training-visuals.md)

## Workout restart after a clock change — 1.5.21 (143)

Start Again checks the original completed workout against the current day and
time before creating a separate attempt. Canceling that attempt leaves the
completed workout and its sets in History.

## Recorded workout details — 1.5.20 (142)

Recorded holds display fractions of a second. Training backups preserve
completed workout records when the effort rating is unavailable.

## Notification permission — 1.5.19 (141)

Reps asks for notification permission on opening if iOS has no decision for
this installation. Choose which reminders to schedule in **Settings → Notifications**.

## Workout controls — 1.5.18 (140)

The added-weight picker stays inside the workout. The rest bar dims the screen
and blocks workout controls until the timer runs out or you tap **Skip**.
Progress photos use a black camera icon on completed workout days.

## Program and inline set logging — 1.5.17 (139)

Start from **Today** or use the sliders to review warm-up, stretching and loads.
Open **Program** to edit the week and exercise library. **Progress → History**
groups workouts by month and supports search. Progress also shows this week's
totals and the calendar. Schedule changes now take effect by date.

For working sets, select the added weight, enter reps or accept the target
and tap the checkmark. Tap a recorded row to correct it during rest.
Timed exercises retain the countdown. [Design and checks](docs/exec-plans/2026-12-12-interface.md)

## Repeated exercises in workouts — 1.5.16 (138)

In **Settings → Workouts → Add Exercises**, tap an exercise once per row
you want to add. Set each row's progression and set count in the workout
editor. Each row keeps its own position and can use a separate load during
preparation. History retains separate recorded sets and effort for each row.
[Implementation and verification](docs/exec-plans/2026-12-12-repeated-workout-exercises.md)

## Notification taps, reserve and bar loads — 1.5.15 (137)

A reminder opens its workout, the locked photo vault, or a new body-weight
entry. The test notification opens Settings → Notifications and confirms the tap.
New exercise ratings use RIR. Timed exercises ask how much longer the hold could
have lasted. History preserves previous Feeling scores.

Turn on **Use Bar** in Settings → Exercises for each exercise that uses it. Set
the bar weight on first use and edit it in Settings → Added Weight → Bar. The
bar is included in recorded loads, whether used alone or with a loaded backpack.
[Implementation and verification](docs/exec-plans/2026-12-05-reminders-rir-bar.md)

## Body weight in workout history — 1.5.13 (135)

Reps applies the current exercise percentage to past and new performances using
the weigh-in closest to the workout date. When two weigh-ins are equally close,
the earlier measurement wins. Changing the percentage or the weigh-ins updates
history and charts. The original set results and added weights stay recorded.
[Implementation and verification](docs/exec-plans/2026-11-28-nearest-body-weight-history.md)

## Workout load, photo stencils and reminders — 1.5.12 (134)

This version introduced **Body Weight %** in the exercise settings and showed
total load in History and charts. Goals and backpack composition use added
weight.

**Take Photo** can use any photo in the private vault as a stencil. The default
uses the latest photo matching the selected pose, and **None** turns it off.
**Photo Session** repeats the photos from the latest day's stack as before.

Tapping a reminder opens the scheduled workout, the locked Physique vault, or
body-weight entry. The test notification opens notification settings.
[Implementation and verification](docs/exec-plans/2026-11-28-workout-load-stencil-reminder-routes.md)

> Installed 1.5.8 (130): native Edit/Done reordering in Progress and Settings → Exercises, sharing one persisted catalogue order.457host tests,13metadata checks, strict lint and native build/inspection pass; direct USB postflight confirms unchanged identity/certificate/capabilities. Native drag/UI await owner review. See [implementation and delivery](docs/exec-plans/2026-11-06-exercise-order.md).

## Historical progression editing — 1.5.11 (133)

Existing historical workouts now offer Progression in each exercise editor,
including archived choices. Saving a new choice preserves workout/exercise/set
IDs, results, loads and Feeling; records move to that progression's history.
Unchanged identities retain their original frozen name/measurement. Changing
repetitions ↔ duration confirms clearing only the local result text for explicit
re-entry. The program and future goals remain unchanged.

Retained recorded rests and untouched interrupted-set timing/load snapshots are
preserved. Retagged legacy L/V occurrences keep distinct chart points while the
session is counted once. Old goal/decision snapshots are invalidated only on the
occurrence whose progression changes. No schema/transfer-format migration.

480 XCTest and 10 Swift Testing cases, strict Swift lint, 13 metadata tests,
actual native app/widget builds and unsigned inspection pass. USB postflight verifies 1.5.11 (133), unchanged identity/capabilities/certificate
and all 28 training tables unchanged. Physical menu/confirmation/accessibility
acceptance is tracked in docs/exec-plans/2026-11-21-history-progression-edit.md.

## Progress next-workout correction — 1.5.10 (132)

Exercise Progress uses a smaller native top content margin. The exercise summary
and Next Workout resolve the program's selected progression, independent of the
progression being inspected in the charts. A native Next Workout menu changes
only that program assignment; goals remain separate. Choose a Goal is hidden
when a progression already has a saved goal. Genuine stale or unavailable goals
still require review.

472 XCTest plus 10 Swift Testing pass, including the verified personal-copy
regression and merged dual-assignment selections. Full Swift lint, 13 metadata
checks, native build and unsigned app/widget inspection pass. USB delivery and postflight verify 1.5.10 (132), unchanged identity, entitlements
and certificate; all 28 training tables are unchanged. Details:
docs/exec-plans/2026-11-21-progress-next-workout.md. Native top spacing,
menu behavior, Dynamic Type and VoiceOver remain owner checks.

## Exercise progressions — 1.5.9 (131)

Exercises now have named manual progressions with optional fixed decimal measurements
and freely entered units. Each progression keeps its own targets and added-weight
goals within the existing workout context. Workouts retain their set counts; an
in-session selection stays local and locks when the first set starts. Progress
filters charts, details and goals by progression; old labels remain frozen.

Schema 22, training archive 11 and CSV 3 preserve older readers' input compatibility.
The targeted personal L-sit/V-sit migration uses verified identities, a full SQLite
recovery copy, a transaction and an idempotent marker; affected active sessions defer
it. The iPhone migration is verified: six L-sit and one V-sit occurrences, unchanged
session/set/rest/decision/goal rows, and V-sit retained in Pull + Abs.

467 XCTest and 10 Swift Testing cases pass, as do strict lint, 13 metadata checks,
real native build, App Intents embedding and unsigned inspection. USB installation
and postflight confirm 1.5.9 (131), unchanged identity/capabilities/certificate and
valid app/widget profiles. Native menus, Dynamic Type and VoiceOver still require
owner acceptance on iPhone. No GitHub publication requested.

> Previous 1.5.7 (129): exercise archives in Progress, load increases below Feeling9 only after all maximum targets, green contour stencil and optional post-capture similarity alignment.454host tests,13metadata checks, strict lint, native build/inspection and actual generated-image renderer/encrypted-metadata probe pass. Real camera and UI remain owner checks. See [implementation and device evidence](docs/exec-plans/2026-11-06-archives-stencil-progression.md).

> Previous 1.5.6 (127): photo stencil at50% adjustable opacity and Photo Session with one step per photo in the latest daily folder, including repeated/unassigned types.436host tests, native generated-image/crypto checks, lint, metadata and build inspection pass. Real camera framing/mirror/timer and UI await owner review. See [implementation and device evidence](docs/exec-plans/2026-11-02-photo-stencil.md).

> Import memory correction 1.5.5 (126), installed on iPhone: actual synthetic imports pass at32MiB (peak47MiB) and500MiB (peak55MiB), compared with146MiB before correction for32MiB. Export disk-full was confirmed SQLite13/13 and resolved by the owner freeing space. The owner confirms the original import now succeeds. See [measurements and scope](docs/exec-plans/2026-11-02-backup-import-memory.md).

> Local candidate 1.5.4 (123): optional complete encrypted vault backup. Source implementation, 427 host tests, strict lint, 13 metadata checks and native bundle inspection pass. Installed on the iPhone after a requested retry; postflight confirms 1.5.4 (123) with the same signer, certificate and entitlements. The owner reports PASS for the native synthetic backup checks. Direct report readback is pending because USB is disconnected; real Files/Face ID and personal-media acceptance remain pending. See [implementation record](docs/exec-plans/2026-11-02-portable-backup-implementation.md).

<img src="https://github.com/user-attachments/assets/592e7645-aa5b-4b73-a24c-8ea2925e3516" />


<p align="center">
  <img alt="release" src="https://img.shields.io/github/v/release/raaaton/Reps" />
  <img alt="stars" src="https://img.shields.io/github/stars/raaaton/Reps" />
  <img alt="forks" src="https://img.shields.io/github/forks/raaaton/Reps" />
  <img alt="issues" src="https://img.shields.io/github/issues/raaaton/Reps" />
</p>

# Reps

Use **Edit** in Progress or Settings → Exercises, drag the native handles, then tap
**Done** to change the shared exercise-list order. The order is retained after
relaunch and included in backups; individual workout exercise order stays separate.

6 November 2026: explicit exercise archiving is available in Settings → Exercises,
with retained results in Progress → Archived Exercises, including exercises with no
recorded sessions. Repetition load increases require every set to meet its maximum
and Feeling strictly below 9, including bodyweight. The private camera offers a
green contour-match stencil and optional post-capture translation, rotation and
uniform-scale alignment, with original/aligned review before saving. Uncertain
matches retain the original; alignment never deforms the body. Shared reference
crops are retained in encrypted metadata for direct photo comparisons. Source and
synthetic checks do not replace testing the real camera on iPhone.

**Reps** is a native, local-first iPhone workout app built for focused training, clear progression, and full ownership of your data.

It is written with **SwiftUI**, **SQLite**, and Apple system APIs. There is no account, backend, analytics, advertising, or in-app runtime network dependency.

Plan your workouts, prepare your added weight, follow each set, rest with Dynamic Island, and review your progress — all offline.

---

## Download

Download the latest IPA from [GitHub Releases](https://github.com/raaaton/Reps/releases/latest). Reps was originally named Sport. Historical release binaries retain the display name they were built with.

Public IPAs are built locally on Linux in **Release** configuration and distributed **unsigned**. Sign the IPA with your own Apple account and a compatible sideloading tool before installing it. Downloading the file alone does not install the app. No personal development certificate or provisioning profile is included.

Requires **iOS 26.0 or later** on iPhone. Dynamic Island appears on supported devices; rest activities also work on the Lock Screen.

Each release provides the IPA directly. See [building and distribution](docs/BUILD.md) for the exact workflow.

---

## Features

### Plan and prepare

- Create and edit workouts, choose their day, and order exercises.
- Set the number of sets per exercise in each workout, such as two push-up sets on Tuesday and four on Saturday, using a compact menu or custom input.
- Track repetitions or timed holds, including free-duration exercises.
- Set precise repetition and added-weight goals.
- Exercise edits update future goals automatically; unavailable weight compositions still require review.
- Progress shows each exercise’s main workout goal, selected by its total target volume.
- Edit timed goals directly, including switching between a duration and untimed holds.
- Edit the backpack’s own weight in kilograms from the same grouped settings section as Maximum Objects. Manage its available load combinations. Set unit weight and available quantity for identical objects; compositions show grouped copies such as Book × 10 without duplicate totals. Set **Maximum Objects** in Added Weight (10 by default, excluding the backpack). Choices prioritize fewer physical copies before applying the 0.5 kg spacing, then appear by ascending weight.
- Review your goals and the actual items needed before starting.

### Train with a clear flow

- One warm-up movement derived from the first working exercise.
- A full-target bodyweight warm-up for weighted goals, or two half-target sets for bodyweight goals.
- Half rest between warm-up sets, followed by full rest before working sets.
- A cancellable 3–2–1 countdown for timed holds.
- Record completed repetitions, duration to the nearest tenth of a second, added weight, and exercise effort (Feeling).
- Correct a recorded set without restarting the rest timer.
- Resume a workout after leaving the app.
- Finish with one timed stretch movement, selected in preparation; each hold stops automatically at its target duration.
- Turn **Stretching** off in **Settings → Training** to skip stretches in every new workout while keeping warm-ups.
- See the real total workout time, including rest and stretching.

### Rest without watching the app

- Persistent rest deadlines between sets and between exercises, with pause, resume, and skip.
- Live Activities on the Lock Screen and Dynamic Island.
- Pause and resume directly from the activity.
- Native minutes/seconds rest picker with 30-second increments.
- Optional 🏋️‍♂️ workout and 📸 monthly photo reminders, with a test notification in Settings.
- A weekly body-weight reminder with a chosen day and time; recording that day’s weight removes its reminder.

### Understand your progress

- Workout and exercise history, with manual entry and corrections.
- Body-weight tracking in kg: one measurement per day, editable history, and a date-based chart.
- Renaming a recorded workout preserves its explicit load decision.
- Shared 3-month, 6-month, and 1-year chart periods.
- Connected charts for average volume, repetitions and work time per set, plus maximum added weight.
- Drag on charts to inspect individual session totals and set counts.
- Period totals, including total isometric work time, and a GitHub-style activity grid from the first completed workout or progress-photo date.
- A current **Streak** in calendar days, including rest days; it breaks after one current week’s worth of consecutive missed scheduled workouts and restarts on the next completion.
- Tap the streak value in **Progress** to choose **Days** or **Largest Unit** (15 days → 2 weeks; 372 days → 1 year).
- Neutral filler cells, crosses for missed scheduled workouts and white camera icons on progress-photo days, without a legend. Missed days use the current enabled schedule and exclude today; photos do not count as completed workouts.
- Explicit next-session suggestions based on completed sets, your goals, effort, and available weight.
- Added-weight choices favor fewer objects even at nearby different weights, then require at least 0.5 kg between choices. For example, 10.2 kg using one object is preferred over 10 kg using five. Existing valid selections and recorded compositions stay intact.
- Review added-weight increases or decreases directly when moving to the next exercise or stretching.
- Choose **Update Goal** or **Keep Current Goal** for load changes; an explicitly chosen different load keeps its associated targets.
- At completion, future goals follow the latest session containing that exercise across all workouts, including actual per-set hold durations. Each workout keeps its set count. Targets use the ceiling-average repetitions or seconds at the highest load actually used in that session. At the same load, recorded performance refreshes the target even when a load increase is declined.
- Warm-up and stretch results remain separate from working-set progression.

### Learn calisthenics skills

- Follow Handstand, L-sit, Planche and Front Lever roadmaps, including optional advanced goals.
- Read offline instructions and open optional demonstration sources in your browser.
- Create your own skills and steps, or duplicate a built-in roadmap.
- Add independent skill blocks to each workout, before strength by default or afterward.
- Practice independently with free practice, timed holds or repetitions; pause and resume saved activity.
- Record attempts, optional notes and declared best holds separately from strength statistics.
- Choose your current step and mark first success or consistent performance yourself.
- Preserve skill configuration, results and active state in JSON backups; CSV replacement keeps skill practices.

### Keep progress media private

- A Face ID-protected Private Vault with Physique photos and movement videos.
- Encrypted originals and thumbnails using CryptoKit AES-GCM.
- Immediate locking when leaving the vault or backgrounding the app, with its preview covered.
- Photo dates and counts remain visible in Progress while images stay locked. Older photo days appear after the next normal vault unlock.
- Date-based photo stacks: Front Relaxed, Front Flexed, Back, and Other.
- Compare matching poses, zoom, and switch between comparison photos.
- Explicit photo export and confirmed deletion.
- Movement folders automatically show Skills you follow, alongside custom movements saved only in the vault.
- Import dated MOV/MP4 videos from Photos, up to 5 minutes and 500 MiB, without changing the original.
- Review technique at 1×, 0.5× or 0.25×; align and compare two videos with shared or separate playback.
- Videos stack by day. Open a stack, then long-press or swipe a clip left for confirmed deletion.
- Imported vault copies permanently omit audio without recompressing the video. Existing clips are converted after the next Face ID unlock; an interrupted or unsupported conversion keeps the encrypted original and retries on a later unlock. Photos originals stay unchanged.
- Saved videos remain available after their Skill is completed, archived or deleted.

The vault uses a device-bound key protected by the current biometric enrollment. In Import and Export, **Include Private Vault** adds every photo, video, thumbnail and movement to a password-encrypted portable backup. Without that option, or with an empty vault, export remains a training JSON with no password. The biometric key is never exported. See [security](docs/SECURITY.md).

### Own your training data

- **Import from Files** and **Export to Files**, with an optional **Include Private Vault** toggle. Training-only/empty-vault exports remain password-free JSON. A nonempty vault produces one encrypted `.repsbackup` file after Face ID and password confirmation; losing the password makes that backup unrecoverable.
- The JSON archive includes calisthenics skills, personal roadmaps, practice results and resumable active state, alongside workouts, working sets, historical goals, warm-up/stretch results, catalogue, schedule, inventory, goals, body-weight measurements and training settings. Legacy CSV import remains supported.
- CSV import replaces training history after preview and confirmation, preserving your configuration.
- JSON restore replaces training data and settings after preview and confirmation.

---

## Privacy by design

- No account or server.
- No analytics, advertising, tracking, or cloud database.
- No application network requests.
- No third-party runtime SDKs.
- Local SQLite storage with transactional migrations.
- Explicit camera, Face ID, and photo-export permissions.
- Private media stay excluded from training-only transfers and automatic system backups. Including the vault in an explicit export encrypts the complete archive, including training.

Reps itself does not upload your data or contact a server. Training data may be included in iOS device backups according to your system settings; the private vault is explicitly excluded. Complete encrypted exports and saving a photo to Photos are user-controlled. Legacy JSON/CSV imports preserve the current vault; complete encrypted restores replace both training and vault after preview and confirmation. The source repository and release IPAs contain no on-device history, private photos, signing keys, or personal provisioning profiles.

---

## Design

Reps favors native iOS components, familiar navigation, system typography, SF Symbols, restrained haptics, and useful animations.

Its visual identity uses **Icy Cyan `#4DD9E8`** with neutral system surfaces. The layered `.icon` app icon gives iOS the foreground shapes and material settings needed for native depth and glass rendering.

The app stays in **portrait** throughout, including full-screen presentations.

The interface is currently **English**. Exercise names and other personal content are preserved as entered.

---

## Technology

| | |
| --- | --- |
| UI | SwiftUI |
| Persistence | SQLite |
| Language | Swift 6.4 |
| Build system | Swift Package Manager + xtool on Linux |
| Minimum OS | iOS 26.0 |
| Rest activities | ActivityKit, WidgetKit, App Intents |
| Photo protection | CryptoKit, Keychain, LocalAuthentication |
| App icon | Layered `.icon`, compiled locally |
| Runtime package dependencies | None |
| Backend / application network access | None |

## Build from source

The development workflow uses Linux and an already-configured Swift Apple SDK and xtool installation. No macOS build runner or Xcode project is required.

```sh
git clone https://github.com/raaaton/Reps.git
cd Reps
bash scripts/release-local.sh
```

The script produces a verified, unsigned IPA in `dist/`, named with the version from the app plist. It does not sign, install, or upload anything.

The icon and App Intents metadata steps use the configured Linux tools described in [BUILD.md](docs/BUILD.md). An Apple SDK is required but is not redistributed here.

---

## Testing and validation

The current suite contains **457 host tests** for the real Swift domain and SQLite code, plus **13 metadata, branding and Skills style checks**. Builds and package inspections also check the real app and widget.

The tests exercise scenarios such as reopening saved data, migrations, rollback, duplicate actions, stale commands, paused rest timers, malformed imports, and workout transitions. Assertions compare the results of those scenarios with the required behavior.

These checks do **not** run SwiftUI or prove Face ID, notifications, haptics, or Live Activity rendering on an iPhone. Physical-device testing is still required. See [TESTING.md](docs/TESTING.md) for examples and current limits.

## Project structure

```text
Sources/
├── Reps/                 # App, native views and platform services
├── RepsCore/             # Domain, SQLite and transitions
├── RepsLiveSupport/      # Shared activity state and adapters
├── RepsRestWidget/       # WidgetKit extension
└── CSQLite/               # System SQLite module
Resources/RepsIcon.icon/  # Editable vector icon layers
Tests/Host/                # Linux domain and persistence tests
Tests/Metadata/            # App Intents metadata regression tests
scripts/                   # Local build, metadata and release verification
```

## Contributing

Issues are welcome. This remains a personal app; there is no commitment to a public support schedule.

## License

See [LICENSE](LICENSE). The app icon adapts a [Phosphor](https://github.com/phosphor-icons/core) silhouette; its MIT notice is retained in [Resources/IconSources](Resources/IconSources) and included in the app.

---

<p align="center"><strong>Reps</strong><br />Native. Offline. Focused.</p>


### Existing installations and backups

Reps updates the same installed app. Its technical bundle/keychain identity and backup markers intentionally retain the legacy name, preserving local training, Face ID vault access, reminders and existing exports. The `sport://` workout-link alias remains supported alongside `reps://`.

The user confirms the video-import alert crash is resolved. Original-file import still fails; 1.5.5 (114) now preserves and displays the precise original diagnostic in the import form. 411 host tests, 13 metadata checks, native builds and USB delivery pass; direct inspection confirms 114 with unchanged identity/signer/entitlements. The original file's acceptance remains unresolved. See the [current investigation](docs/exec-plans/2026-10-25-visible-video-errors.md).
