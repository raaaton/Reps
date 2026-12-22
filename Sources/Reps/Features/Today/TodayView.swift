import RepsCore
import SportLiveSupport
import SwiftUI

struct TodayView: View {
  private enum ReminderDetail: Hashable {
    case history(String)
    case schedule(String)
  }

  @State private var selection: Date?
  @State private var starting = false
  @State private var startError: String?
  @EnvironmentObject private var store: TrainingStore
  @Binding var workoutReminder: WorkoutReminder?
  @State private var route: WorkoutRoute?
  @State private var reminderDetail: ReminderDetail?
  @State private var skillPracticeID: String?
  @State private var restartSource: WorkoutSummary?

  init(workoutReminder: Binding<WorkoutReminder?>) {
    _workoutReminder = workoutReminder
  }

  var body: some View {
    TrainingContent { snapshot in
      TimelineView(.periodic(from: .now, by: 60)) { context in
        let today = context.date
        let date = selection ?? today
        List {
          Section {
            WorkoutWeek(
              snapshot: snapshot, today: today, history: store.workouts.history,
              selection: $selection
            )
            .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
          }
          if let practice = store.activeSkillPractice {
            Section("Practice in Progress") {
              Button("Resume \(practice.definition.name)", systemImage: "play.fill") {
                skillPracticeID = practice.id
              }
            }
          }
          if let active = store.workouts.active {
            Section("Workout in Progress") {
              VStack(alignment: .leading, spacing: 4) {
                Text(active.name).font(TrainingStyle.title)
                if let practice = active.currentSkill {
                  Text("Skills · " + (practice.step?.name ?? practice.definition.name))
                    .foregroundStyle(.secondary)
                } else if let step = active.currentSupport {
                  Text("\(step.kind == .warmUp ? "Warm-up" : "Stretch") · \(step.name)")
                    .foregroundStyle(.secondary)
                } else if let exercise = active.currentExercise {
                  Text(exercise.definition.name).foregroundStyle(.secondary)
                  Text(
                    "\(exercise.sets.count) of \(exercise.definition.setCount) sets recorded"
                  )
                  .font(.subheadline).foregroundStyle(.secondary)
                }
              }
            }
            Section {
              Button {
                route = WorkoutRoute(scheduleID: nil, workoutID: active.id)
              } label: {
                Label("Resume Workout", systemImage: "play.fill")
                  .frame(maxWidth: .infinity)
              }
              .trainingAction().controlSize(.large)
              .listRowBackground(Color.clear).listRowSeparator(.hidden)
            }
          }
          if selection != nil || store.workouts.active != nil || store.activeSkillPractice != nil {
            DayPreview(
              snapshot: snapshot, today: today, date: date, history: store.workouts.history)
          } else {
            if let schedule = snapshot.schedule(on: context.date) {
              let assignments = snapshot.workoutAssignments(for: schedule)
              if let completed = completedWorkout(scheduleID: schedule.id, date: context.date) {
                Section {
                  NavigationLink {
                    WorkoutHistoryDetail(workoutID: completed.id)
                  } label: {
                    Label {
                      VStack(alignment: .leading, spacing: 4) {
                        Text(completed.name).font(TrainingStyle.title)
                        Text("Workout complete · \(completed.setCount) sets").font(.subheadline)
                          .foregroundStyle(.secondary)
                      }
                    } icon: {
                      Image(systemName: "checkmark.circle.fill").font(.title2)
                    }
                  }
                  Button("Start Again", systemImage: "arrow.counterclockwise") {
                    restartSource = completed
                  }
                }
              } else {
                Section {
                  let needsLoad = assignments.contains {
                    !store.isLoadAvailable(
                      $0.preparedLoad(in: snapshot, overrides: [:]), for: $0.exercise)
                  }
                  VStack(alignment: .leading, spacing: 12) {
                    Text(context.date, format: .dateTime.weekday(.wide).day().month(.abbreviated))
                      .trainingHeader()
                    Text(schedule.name).font(TrainingStyle.title).accessibilityAddTraits(.isHeader)
                    HStack(spacing: 18) {
                      Text("\(assignments.count) exercises")
                      Text("\(assignments.reduce(0){$0 + $1.exercise.setCount}) sets")
                    }.font(.subheadline.weight(.medium)).monospacedDigit()
                    if needsLoad {
                      Label(
                        "Review unavailable loads before starting",
                        systemImage: "exclamationmark.triangle"
                      )
                      .font(.subheadline)
                    }
                    ViewThatFits(in: .horizontal) {
                      workoutButtons(schedule.id, needsLoad: needsLoad, stacked: false)
                      workoutButtons(schedule.id, needsLoad: needsLoad, stacked: true)
                    }.padding(.top, 6).disabled(starting)
                  }
                  .environment(\.colorScheme, .dark)
                  .trainingSpotlight()
                }
                Section("Exercises") {
                  ForEach(assignments) { assignment in
                    ExerciseGoalRow(
                      exercise: assignment.exercise, scheduleID: schedule.id,
                      assignmentID: assignment.assignmentID, showsName: true)
                  }
                  RestDurationButton(seconds: snapshot.restSeconds)
                }
              }
            } else {
              Section {
                VStack(alignment: .leading, spacing: 6) {
                  Text("Rest Day").font(TrainingStyle.title)
                  if let next = (1...7).compactMap({
                    Calendar.current.date(byAdding: .day, value: $0, to: context.date)
                  }).compactMap({ snapshot.schedule(on: $0) }).first {
                    Text("Next · \(next.name) on \(TrainingLabels.weekday(next.weekday))")
                      .foregroundStyle(.secondary)
                  } else {
                    Text("Plan a workout in Program.").foregroundStyle(.secondary)
                  }
                }
                .trainingSpotlight()
              }
            }
          }
          if selection == nil && store.workouts.active == nil && store.activeSkillPractice == nil {
            let key = WorkoutClock.dayKey(Int(today.timeIntervalSince1970 * 1000))
            let primary = snapshot.schedule(on: today).flatMap {
              completedWorkout(scheduleID: $0.id, date: today)
            }
            let others = store.workouts.history.filter {
              $0.dayKey == key && $0.status == .completed
                && $0.id != primary?.id
            }
            if !others.isEmpty {
              Section("Other Workouts") {
                ForEach(others) { result in
                  NavigationLink {
                    WorkoutHistoryDetail(workoutID: result.id)
                  } label: {
                    LabeledContent(result.name, value: "\(result.setCount) sets")
                  }
                }
              }
            }
          }
        }
        .trainingList()
        .contentMargins(.top, 4, for: .scrollContent)
        .repsAnimation(value: selection)
      }
    }
    .navigationTitle(
      selection.map { $0.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)) } ?? "Today"
    )
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      if selection != nil {
        ToolbarItem(placement: .primaryAction) { Button("Today") { selection = nil } }
      }
    }
    .alert(
      "Workout Not Started",
      isPresented: Binding(get: { startError != nil }, set: { if !$0 { startError = nil } })
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(startError ?? "")
    }
    .onChange(of: store.pendingWorkoutID, initial: true) { _, _ in openLinkedWorkout() }
    .onChange(of: store.isReady) { _, _ in openLinkedWorkout() }
    .onChange(of: store.workouts.active?.id) { _, _ in openLinkedWorkout() }
    .onChange(of: store.workouts.history) { _, _ in openLinkedWorkout() }
    .onChange(of: workoutReminder, initial: true) { _, _ in openWorkoutReminder() }
    .onChange(of: store.isReady) { _, _ in openWorkoutReminder() }
    .navigationDestination(item: $reminderDetail) { detail in
      switch detail {
      case .history(let id): WorkoutHistoryDetail(workoutID: id)
      case .schedule(let id): ScheduleDetailView(scheduleID: id)
      }
    }
    .sheet(
      isPresented: Binding(
        get: { skillPracticeID != nil }, set: { if !$0 { skillPracticeID = nil } })
    ) {
      if let id = skillPracticeID { NavigationStack { SkillPracticeView(practiceID: id) } }
    }
    .fullScreenCover(item: $route) { WorkoutFlowView(route: $0) }
    .repsConfirmation(
      "Start Again?",
      isPresented: Binding(
        get: { restartSource != nil }, set: { if !$0 { restartSource = nil } }),
      presenting: restartSource
    ) { source in
      Button("Start Again") {
        route = WorkoutRoute(
          scheduleID: source.scheduleID, workoutID: nil, restartingWorkoutID: source.id)
        restartSource = nil
      }
      Button("Cancel", role: .cancel) { restartSource = nil }
    } message: { _ in
      Text("Your previous workout will remain in history. A new workout will be created.")
    }
  }
  private func workoutButtons(_ id: String, needsLoad: Bool, stacked: Bool) -> some View {
    let layout =
      stacked ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))
    return layout {
      if !needsLoad {
        Button {
          start(id)
        } label: {
          Label(starting ? "Starting…" : "Start", systemImage: "play.fill")
            .fixedSize(horizontal: !stacked, vertical: true).frame(maxWidth: .infinity)
        }.trainingAction().accessibilityLabel("Start Workout")
      }
      Button {
        route = WorkoutRoute(scheduleID: id, workoutID: nil)
      } label: {
        Label(needsLoad ? "Review Loads" : "Prepare", systemImage: "slider.horizontal.3")
          .fixedSize(horizontal: !stacked, vertical: true).frame(maxWidth: .infinity)
      }.buttonStyle(.bordered).tint(.white).labelStyle(.titleAndIcon)
        .accessibilityHint("Adjust weights, rest, warm-up and stretching")
    }.controlSize(.large)
  }

  private func start(_ id: String) {
    guard !starting else { return }
    starting = true
    Task {
      defer { starting = false }
      do {
        let session = try await store.startWorkout(scheduleID: id)
        route = WorkoutRoute(scheduleID: nil, workoutID: session)
      } catch { startError = error.localizedDescription }
    }
  }
  private func openLinkedWorkout() {
    guard let id = store.pendingWorkoutID, case .ready = store.phase else { return }
    selection = nil
    route = WorkoutRoute(scheduleID: "", workoutID: id)
    store.consumeWorkoutLink()
  }
  private func openWorkoutReminder() {
    guard let workoutReminder, case .ready(let snapshot) = store.phase else { return }
    self.workoutReminder = nil
    selection = nil
    let target = workoutReminder.target(in: snapshot, workouts: store.workouts, now: Date())
    switch target {
    case .prepare(let id):
      if store.activeSkillPractice == nil {
        route = WorkoutRoute(scheduleID: id, workoutID: nil)
      } else {
        reminderDetail = .schedule(id)
      }
    case .resume(let id):
      route = WorkoutRoute(scheduleID: nil, workoutID: id)
    case .history(let id):
      reminderDetail = .history(id)
    case .schedule(let id):
      reminderDetail = .schedule(id)
    }
  }
  private func completedWorkout(scheduleID: String, date: Date) -> WorkoutSummary? {
    let day = WorkoutClock.dayKey(Int(date.timeIntervalSince1970 * 1000))
    return store.workouts.history.first { workout in
      workout.scheduleID == scheduleID && workout.dayKey == day
        && workout.status == WorkoutStatus.completed
    }
  }

}

struct ScheduleDetailView: View {
  let scheduleID: String
  @State private var editing = false

  var body: some View {
    TrainingContent { snapshot in
      if let schedule = snapshot.schedules.first(where: { $0.id == scheduleID }) {
        List {
          Section {
            LabeledContent("Day", value: TrainingLabels.weekday(schedule.weekday))
            LabeledContent("Workout", value: schedule.isEnabled ? "Enabled" : "Disabled")
          }
          Section("Active Exercises") {
            ForEach(snapshot.workoutAssignments(for: schedule)) { assignment in
              let exercise = assignment.exercise
              VStack(alignment: .leading, spacing: 4) {
                Text(exercise.displayName)
                Text(TrainingLabels.target(exercise)).font(.subheadline).foregroundStyle(.secondary)
              }
            }
            if snapshot.exercises(for: schedule).isEmpty {
              Text("No Active Exercises").foregroundStyle(.secondary)
            }
          }
          Section {
            RestDurationButton(seconds: snapshot.restSeconds)
            Button("Edit Workout", systemImage: "pencil") { editing = true }
          }
        }
        .navigationTitle(schedule.name)
        .sheet(isPresented: $editing) {
          NavigationStack { ScheduleEditor(schedule: schedule, snapshot: snapshot) }
        }
      } else {
        ContentUnavailableView(
          "Workout Deleted", systemImage: "calendar",
          description: Text("Find your other workouts in Today.")
        )
        .navigationTitle("Workout")
      }
    }
    .navigationBarTitleDisplayMode(.inline)
  }
}
