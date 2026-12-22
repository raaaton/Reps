import RepsCore
import SwiftUI

struct ProgressionView: View {
  @EnvironmentObject private var store: TrainingStore
  @EnvironmentObject private var vault: PhotoVaultStore
  @Environment(\.scenePhase) private var scenePhase
  @Binding var photoReminder: UUID?
  @State private var vaultOpen = false
  @State private var bodyWeightOpen = false
  @State private var bodyWeightVisible = false
  @State private var weightDraft: BodyWeightDraft?
  @State private var awaitingModalDismissal = false
  @State private var selectedDay: AttendanceDay?
  @State private var byExercise = false

  init(photoReminder: Binding<UUID?>) {
    _photoReminder = photoReminder
  }

  var body: some View {
    TrainingContent { snapshot in
      VStack(spacing: 0) {
        Picker("Progress", selection: $byExercise) {
          Text("Overview").tag(false)
          Text("Exercises").tag(true)
        }.pickerStyle(.segmented).padding(.horizontal, 20).padding(.vertical, 8)
        if byExercise {
          ExerciseProgressIndex(snapshot: snapshot)
        } else {
          overview(snapshot)
        }
      }
    }
    .navigationTitle("Progress").navigationBarTitleDisplayMode(.inline)
    .navigationDestination(isPresented: $bodyWeightOpen) {
      bodyWeightView
    }
    .onChange(of: store.bodyWeightEntryRequest, initial: true) { _, _ in openBodyWeightRequest() }
    .onChange(of: store.isReady) { _, _ in openBodyWeightRequest() }
    .onChange(of: photoReminder, initial: true) { _, _ in openPhotoRequest() }
    .task { openBodyWeightRequest() }
    .task(id: scenePhase) {
      if scenePhase == .active { await vault.refreshPhotoActivity() }
    }
    .fullScreenCover(isPresented: $vaultOpen, onDismiss: vaultDismissed) { PhotoVaultView() }
    .sheet(item: $selectedDay, onDismiss: modalDismissed) { day in
      NavigationStack {
        AttendanceDayView(day: day).toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Close", systemImage: "xmark") { selectedDay = nil }.tint(TrainingStyle.mark)
              .labelStyle(.iconOnly)
          }
        }
      }
    }
  }

  private func overview(_ snapshot: TrainingSnapshot) -> some View {
    TimelineView(.periodic(from: .now, by: 60)) { context in
      let scheduledWeekdays = Set(
        snapshot.schedules.filter {
          $0.isEnabled && !snapshot.exercises(for: $0).isEmpty
        }.map(\.weekday))
      let days = TrainingAnalytics.attendance(
        history: summaries, scheduledWeekdays: scheduledWeekdays, ending: context.date,
        photoCounts: vault.photoActivity?.countsByDay ?? [:],
        attendancePlan: snapshot.attendancePlan)
      List {
        Section("This Week") {
          WeeklySummary(days: days.suffix(TrainingSnapshot.isoWeekday(on: context.date)))
          NavigationLink {
            HistoryView()
          } label: {
            Label("History", systemImage: "clock.arrow.circlepath")
          }
        }
        Section {
          NavigationLink {
            bodyWeightView
          } label: {
            VStack(alignment: .leading, spacing: 4) {
              Text("Body Weight").font(TrainingStyle.heading)
              if let latest = store.bodyWeights.last {
                Text(
                  "\(BodyWeightPresentation.value(latest.grams)) · \(WorkoutLabels.day(latest.dayKey))"
                )
                .font(.subheadline).foregroundStyle(.secondary)
              } else {
                Text("No measurements yet").font(.subheadline).foregroundStyle(.secondary)
              }
            }
          }
          Button {
            vaultOpen = true
          } label: {
            Label("Private Vault", systemImage: "lock")
          }.foregroundStyle(.primary)
        }
        Section("Consistency") {
          StreakSummaryRow(
            days: WorkoutStreak.days(attendance: days, workoutsPerWeek: scheduledWeekdays.count))
          AttendanceGrid(days: days) { selectedDay = $0 }
          NavigationLink("View Days as a List") { AttendanceListView(days: days) }
          if vault.photoActivity?.needsUnlock == true {
            Text("Unlock Private Vault once to show earlier photo days here.")
              .font(.footnote).foregroundStyle(.secondary)
          }
          if let error = vault.photoActivityError {
            Text(error).font(.footnote).foregroundStyle(.secondary)
          }
        }
      }
      .trainingList()
      .contentMargins(.top, 4, for: .scrollContent)
    }
  }

  private func vaultDismissed() {
    vault.lock()
    modalDismissed()
  }
  private func modalDismissed() {
    awaitingModalDismissal = false
    openPhotoRequest()
    openBodyWeightRequest()
  }

  private func openPhotoRequest() {
    guard photoReminder != nil else { return }
    if weightDraft != nil {
      awaitingModalDismissal = true
      weightDraft = nil
    }
    guard !dismissProgressModal() else { return }
    photoReminder = nil
    vaultOpen = true
  }

  private func openBodyWeightRequest() {
    guard store.isReady, store.bodyWeightEntryRequest != nil else { return }
    guard !dismissProgressModal(), !bodyWeightVisible else { return }
    bodyWeightOpen = true
  }

  private func dismissProgressModal() -> Bool {
    if vaultOpen {
      awaitingModalDismissal = true
      vault.lock()
      vaultOpen = false
    }
    if selectedDay != nil {
      awaitingModalDismissal = true
      selectedDay = nil
    }
    return awaitingModalDismissal
  }

  private var bodyWeightView: some View {
    BodyWeightView(draft: $weightDraft, editorDismissed: modalDismissed)
      .onAppear { bodyWeightVisible = true }
      .onDisappear { bodyWeightVisible = false }
  }

  private var summaries: [WorkoutSummary] { TrainingAnalytics.summaries(in: store.workouts) }
}

private struct WeeklySummary: View {
  let days: ArraySlice<AttendanceDay>
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let workouts = days.flatMap(\.workouts).filter { $0.status == .completed }
    let duration = workouts.reduce(0) { total, item in
      total + max(0, ((item.endedAt ?? item.startedAt) - item.startedAt) / 60000)
    }
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    layout {
      value("\(workouts.count)", "Workouts")
      value("\(workouts.reduce(0){ $0 + $1.setCount })", "Sets")
      if !workouts.isEmpty
        && workouts.allSatisfy({ $0.scheduleID != "manual" && ($0.endedAt ?? 0) > $0.startedAt })
      {
        value("\(duration)", "Minutes")
      } else {
        value("\(days.filter{$0.state == .completed}.count)", "Active days")
      }
    }.padding(.vertical, 8)
  }
  private func value(_ text: String, _ label: String) -> some View {
    VStack(alignment: .leading, spacing: 3) {
      TrainingNumber(value: text)
      Text(label).font(.footnote.weight(.medium)).foregroundStyle(.secondary)
    }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
  }
}

private struct ExerciseProgressIndex: View {
  @EnvironmentObject private var store: TrainingStore
  @StateObject private var exerciseOrder = ExerciseOrderEditor()
  let snapshot: TrainingSnapshot

  var body: some View {
    let exercises = exerciseOrder.displayed(snapshot.exercises)
    List {
      if exercises.isEmpty {
        NavigationLink("Set Up Exercises") { ExercisesView() }
      }
      Section {
        ForEach(exercises) { exercise in
          NavigationLink {
            ExerciseProgressView(exercise: exercise)
          } label: {
            VStack(alignment: .leading, spacing: 4) {
              Text(exercise.name).font(.headline)
              if snapshot.needsGoalReview(for: exercise, availableLoads: store.availableLoads) {
                Text("Review needed").font(.subheadline).foregroundStyle(.secondary)
              } else if let goal = snapshot.primaryGoal(for: exercise) {
                GoalDescription(goal: goal).font(.subheadline).foregroundStyle(.secondary)
              } else {
                Text("Goal and Progress").font(.subheadline).foregroundStyle(.secondary)
              }
            }
          }
          .moveDisabled(exerciseOrder.saving)
        }
        .onMove { source, destination in
          exerciseOrder.move(from: source, to: destination, exercises: exercises, store: store)
        }
      }
      Section {
        NavigationLink {
          ArchivedExercisesView()
        } label: {
          Label("Archived Exercises", systemImage: "archivebox")
        }
      }

    }
    .trainingList()
    .contentMargins(.top, 4, for: .scrollContent)
    // Keep the native list out of the invalid deletion batch seen on iPhone.
    .id(snapshot.exercises.map(\.id).sorted())
    .modifier(ExerciseOrderControls(editor: exerciseOrder))
  }
}
