![Reps barbell icon](docs/images/header.png)

<p align="center">
  <img alt="release" src="https://img.shields.io/github/v/release/raaaton/Reps" />
  <img alt="stars" src="https://img.shields.io/github/stars/raaaton/Reps" />
  <img alt="forks" src="https://img.shields.io/github/forks/raaaton/Reps" />
  <img alt="issues" src="https://img.shields.io/github/issues/raaaton/Reps" />
</p>

# Reps

**Reps** is a native iPhone app for strength training and calisthenics. Plan your week, log reps and timed holds, and see what to aim for next time.

Built with **SwiftUI**, **SQLite**, and Apple system APIs, Reps works offline without an account, backend, analytics, or ads.

Open **Today** to start the scheduled workout. Use **Program** to plan a session around the equipment you have. In **Progress**, see how your training has changed over time.

<p align="center">
  <img width="31%" alt="Today showing the Full body workout, exercise targets and rest time" src="docs/images/today-iphone.png" />
  <img width="31%" alt="Program showing the weekly schedule, exercises, skills and equipment" src="docs/images/program-iphone.png" />
  <img width="31%" alt="Progress showing a three-month streak and the attendance calendar" src="docs/images/progress-iphone.png" />
</p>

---

## Distribution

Download the latest **[Reps IPA](https://github.com/raaaton/Reps/releases/latest)** for iPhone running **iOS 26 or later**.

Each release includes an unsigned IPA. Sign the app and its widget with your own Apple account using a compatible sideloading tool before installing.

Reps was previously called Sport. The original bundle identifiers and backup format markers are retained for existing installations.

---

## Version 1.5

The latest updates bring a monochrome interface and a layered barbell icon to Reps. The biggest changes are in the steps between opening a workout and finishing a set.

- Start directly from Today or review loads, warm-up, stretching, and rest in **Prepare**.
- Set one rep range across an exercise’s progressions. Use the default rest or choose a duration for that exercise.
- Add the same exercise twice with different progressions, set counts, and loads.
- Log reps in place and use a countdown for timed holds.
- See the next set during rest and correct the last one without resetting the timer.
- Review weekly totals alongside History. Past attendance follows the schedule in effect on each day.

See the [release notes](https://github.com/raaaton/Reps/releases) for individual updates.

---

## Features

### Create your first workout

A fresh installation starts with an empty program and bodyweight only. In **Today**, choose **Create Workout**, name the session, and add your first exercise. The workout defaults to today. You can change the day before saving.

Use **Set Up Equipment** to configure your own backpack, bar, or dumbbells, or **Import from Files** to restore a backup. Updating Reps keeps your existing program and history.

### Plan your week

A workout can include skill practice, a warm-up, working sets, and a stretch. Arrange exercises in the order you want to perform them.

```text
Friday · Front lever
├── Front lever holds · Full        2 sets
└── Front lever holds · Bent legs   3 sets
```

Each entry keeps its own targets. You can start with a harder variation and finish with an easier one while keeping their results separate in History.

### Prepare your equipment

Set the empty backpack, bar, and dumbbell handle weights. Record books and plates in separate lists. The backpack can use both lists. Dumbbells use plates.

Choose the equipment on each exercise. Reps balances a pair of dumbbells across four ends, or balances one dumbbell across two ends if you enable **Single Dumbbell**. You can limit how many plates fit per end. Reps shows the weight of one dumbbell and uses the total added weight for progression across equipment.

In **Available Loads**, switch between **Backpack**, **Backpack + Bar**, and **Dumbbells** to browse the combinations for each. Identical plate layouts are listed once with “per end”.

- Review the exact items needed for a target load.
- Limit how many objects you want to carry.
- Change a load for one session while keeping your usual goal.
- Revisit the original load breakdown even after your inventory changes.

---

## Training

### Log a set

For repetitions, accept the target or enter the number you completed. For holds, start the countdown and record the duration to a tenth of a second.

After the exercise, estimate how many reps or seconds you had left. Reps uses your results, effort, and available equipment to suggest a goal for next time. You decide whether to accept a load change.

### Rest between sets

The rest timer keeps its deadline when you leave the app. A Live Activity shows the remaining time on the Lock Screen and on Dynamic Island on supported iPhones.

- Pause or resume from the Live Activity.
- Skip rest in the app when you're ready.
- Correct the previous set while the clock keeps running.

---

## Calisthenics skills

Follow built-in roadmaps for **Handstand**, **L-sit**, **Planche**, and **Front Lever**, or create your own.

- Read step-by-step instructions offline.
- Practice on its own or add a skill block before or after strength work.
- Record attempts, notes, and best holds separately from strength statistics.
- Mark a first success and consistent performance as separate milestones.

---

## History & progress

**Progress** brings together your streak, attendance calendar, weekly totals, and body weight. Search History by workout, review individual sets, or correct a past session.

- Explore three months, six months, or a year of training.
- Drag across a chart to inspect individual sessions.
- Compare repetitions, hold times, volume, and maximum added weight.
- Track body weight over time and review the measurement associated with a workout.
- Enter an optional muscle percentage at each weigh-in. Switch to Muscle Mass to chart kilograms over time.

---

## Private Vault

Keep progress photos and movement videos behind Face ID. Compare matching poses or line up two attempts at the same movement and review them in slow motion.

Photos and videos lock when you leave the vault or background the app. **Photo dates and counts remain visible in Progress** while the images are locked. Imported video copies are silent. The originals in Photos stay unchanged.

---

## Settings

- Configure rest intervals, stretching, and added weight.
- Set workout reminders, a weekly weigh-in, and a monthly photo reminder.
- Choose how to display your streak.
- Import or export your data through Files.

---

## Backup & restore

| Export | Contents | Protection |
| --- | --- | --- |
| Training JSON | Workouts, history, skills, schedules, equipment, measurements, and settings | Plain JSON |
| Full `.repsbackup` | Training data and all private media | Password-encrypted archive |

CSV and training JSON transfers have no fixed file-size cap. Large files still depend on available memory and storage.

Choose **Include Private Vault** with a nonempty vault to create a full backup. Keep the password safe. A lost password cannot be recovered.

Review the preview before confirming a restore. Training JSON replaces training data and settings while preserving the vault. A full restore replaces both. Legacy CSV import is also available for replacing training history.

---

## Privacy by design

- No account, tracking, advertising, or third-party runtime SDKs.
- Training records live in a local SQLite database. They may be included in iOS device backups according to your settings.
- Private media and thumbnails are encrypted with AES-GCM and excluded from automatic device backups.
- The vault key stays on the device and is protected by the current biometric enrollment.

See [Security](docs/SECURITY.md) for the vault and portable backup design.

---

## Design

Reps follows the system light or dark appearance. Large timers and high-contrast set controls keep the next action visible during training. The four native tabs use system typography and SF Symbols.

The iPhone interface is in English and uses portrait orientation.

---

## Technology

| Component | Implementation |
| --- | --- |
| Language | Swift 6.4 |
| Interface | SwiftUI |
| Storage | SQLite with transactional migrations |
| Live Activities | ActivityKit, WidgetKit, App Intents |
| Vault | CryptoKit, Keychain, LocalAuthentication |
| Build | Swift Package Manager and xtool on Linux |

---

## Project structure

```text
Sources/
├── Reps/                # iPhone interface and platform services
├── RepsCore/            # Training logic, persistence and transfers
├── RepsLiveSupport/     # Shared Live Activity state
├── RepsRestWidget/      # Rest timer extension
└── CSQLite/             # System SQLite bindings
Resources/RepsIcon.icon/ # Layered app icon
Tests/                   # Host and metadata tests
scripts/                 # Build and release verification
```

---

## Build from source

### Requirements

The Linux workflow uses Swift 6.4, xtool with a registered iOS SDK, Python 3, and local tools for icon compilation and App Intents metadata. See [Build instructions](docs/BUILD.md) for the toolchain details.

```bash
git clone https://github.com/raaaton/Reps.git
cd Reps
swift test --package-path Tests/Host
```

For a first build, compile the icon and generate the app and widget metadata before running the release checks.

```bash
python3 scripts/build-app-icon.py
mkdir -p .build/live-metadata/{app,widget}/Metadata.appintents
xtool dev build
python3 scripts/build-live-metadata.py
xtool dev build
bash scripts/release-local.sh
```

The script writes an unsigned, versioned IPA to `dist/`. It does not install or upload the app.

---

## Testing & validation

Host tests cover workout transitions, timers, migrations, backup restores, and recovery after interruption. The release script also checks Swift formatting, metadata, app identity, and the packaged widget.

Face ID, notifications, haptics, and Live Activities still need [testing on an iPhone](docs/TESTING.md).

---

## Principles

**Keep the next set easy to find.** The current target, load, and timer should be readable at a glance.

**Preserve the record.** Changing a plan or replacing equipment should leave past workouts intact.

**Keep training offline.** The full workout and its history should be available wherever you train.

---

## Contributing

Issues are welcome. Reps is a personal project with no fixed support schedule.

---

## License

Reps is available under the [MIT License](LICENSE). The barbell adapts a [Phosphor](https://github.com/phosphor-icons/core) silhouette. Its [MIT notice](Resources/IconSources/PHOSPHOR-LICENSE.txt) is included in the app.

---

<p align="center">
  <strong>Reps</strong><br />
  Native. Offline. Focused.
</p>
