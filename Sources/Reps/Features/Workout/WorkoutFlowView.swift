import RepsCore
import SwiftUI

struct WorkoutRoute: Identifiable {
  let id = UUID()
  let scheduleID: String?
  let workoutID: String?
  var restartingWorkoutID: String? = nil
}

struct WorkoutFlowView: View {
  @Environment(\.dismiss) private var dismiss
  let route: WorkoutRoute
  @State private var workoutID: String?

  init(route: WorkoutRoute) {
    self.route = route
    _workoutID = State(initialValue: route.workoutID)
  }

  var body: some View {
    NavigationStack {
      Group {
        if let workoutID {
          WorkoutSessionView(workoutID: workoutID)
            .transition(.opacity)
        } else if let scheduleID = route.scheduleID {
          WorkoutPreparationView(
            scheduleID: scheduleID, restartingWorkoutID: route.restartingWorkoutID
          ) { workoutID = $0 }
          .transition(.opacity)
        }
      }
      .repsAnimation(value: workoutID)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("Close", systemImage: "xmark") { dismiss() }.tint(TrainingStyle.mark)
        }
      }
    }
  }
}

private struct WorkoutPreparationView: View {
  @EnvironmentObject private var store: TrainingStore
  let scheduleID: String
  let restartingWorkoutID: String?
  let onStart: (String) -> Void
  @State private var stretch: StretchMovement?
  @State private var warmUpSets: Int?
  @State private var stretchSeconds = 30
  @State private var overrides: [String: AvailableLoad] = [:]
  @State private var starting = false
  @State private var error: String?

  var body: some View {
    TrainingContent { snapshot in
      if let schedule = snapshot.schedules.first(where: { $0.id == scheduleID }) {
        List {
          if !schedule.skills.isEmpty {
            Section("Skills · " + schedule.skillPlacement.name) {
              ForEach(schedule.skills) { block in
                VStack(alignment: .leading, spacing: 4) {
                  Text(snapshot.skills.first { $0.id == block.skillID }?.name ?? "Skill")
                  Text(
                    snapshot.skills.first { $0.id == block.skillID }?.steps.first {
                      $0.id == block.stepID
                    }?.name ?? "Step"
                  )
                  .font(.subheadline).foregroundStyle(.secondary)
                  if let equipment = snapshot.skills.first(where: { $0.id == block.skillID })?.steps
                    .first(where: { $0.id == block.stepID })?.equipment, !equipment.isEmpty
                  {
                    Text("Equipment: " + equipment).font(.subheadline).foregroundStyle(.secondary)
                  }
                  if let seconds = block.configuration.referenceSeconds,
                    block.configuration.format == .freePractice
                  {
                    Text("Practice reference: \(WorkoutLabels.elapsed(seconds * 1000))").font(
                      .caption
                    ).foregroundStyle(.secondary)
                  }
                }
              }
            }
          }
          let assignments = snapshot.workoutAssignments(for: schedule)
          if let first = assignments.first {
            WorkoutSupportPreview(
              first: first.exercise, goal: first.goal,
              override: overrides[first.assignmentID]
                ?? store.equipmentLoad(first.goal?.load ?? .bodyweight, for: first.exercise),
              restSeconds: snapshot.restSeconds,
              stretchingEnabled: snapshot.stretchingEnabled,
              stretch: $stretch, stretchSeconds: $stretchSeconds, warmUpSets: $warmUpSets)
          }
          Section("Planned Exercises") {
            ForEach(assignments) { assignment in
              let exercise = assignment.exercise
              VStack(alignment: .leading, spacing: 4) {
                ExerciseGoalRow(
                  exercise: exercise, scheduleID: schedule.id,
                  assignmentID: assignment.assignmentID, showsName: true
                )
              }
            }
          }
          BackpackPreparation(
            assignments: assignments, overrides: $overrides)
          Section {
            LabeledContent(
              "Rest Between Sets", value: TrainingLabels.rest(snapshot.restSeconds))
          } footer: {
            Text(
              "Goals and rest duration stay fixed during this workout."
            )
          }
        }
        .safeAreaInset(edge: .bottom) {
          Button {
            start()
          } label: {
            WorkoutActionLabel(
              title: starting
                ? "Starting…" : (restartingWorkoutID != nil ? "Start Again" : "Start Workout"),
              systemImage: "play.fill", isWorking: starting)
          }.trainingAction().controlSize(.large).disabled(starting)
            .padding(.horizontal, 20).padding(.vertical, 10).background(.bar)
        }
        .trainingList()
        .navigationTitle(schedule.name)
      } else {
        ContentUnavailableView(
          "Workout Deleted", systemImage: "calendar",
          description: Text("Close this screen and check Workouts."))
      }
    }
    .alert(
      "Workout Not Started",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("OK", role: .cancel) { error = nil }
    } message: {
      Text(error ?? "")
    }
  }

  private func start() {
    starting = true
    Task {
      defer { starting = false }
      do {
        onStart(
          try await store.startWorkout(
            scheduleID: scheduleID, restartingWorkoutID: restartingWorkoutID,
            loadOverrides: overrides, stretch: stretch,
            stretchSeconds: stretchSeconds, warmUpSets: warmUpSets))
      } catch {
        self.error = error.localizedDescription
      }
    }
  }
}

struct WorkoutSessionView: View {
  private struct LoadSelection: Identifiable {
    let id = UUID()
    let exercise: TrainingExercise
    let selected: AvailableLoad
    let onSelect: (AvailableLoad) -> Void
  }
  @State private var loadSelection: LoadSelection?
  @EnvironmentObject private var store: TrainingStore
  let workoutID: String
  @State private var correcting: WorkoutSet?
  @State private var terminal: WorkoutSession?
  @State private var loadError: String?
  @State private var actionError: String?
  @State private var busy = false
  @State private var confirmCancel = false
  @FocusState private var focused: WorkoutInputField?

  private var session: WorkoutSession? {
    if store.workouts.active?.id == workoutID { return store.workouts.active }
    return loadError == nil ? terminal : nil
  }

  var body: some View {
    sessionContent
      .repsAnimation(value: session?.status)
      .disabled(store.workouts.active?.id != workoutID && terminal?.status == .active)
      .onChange(of: store.workouts.active, initial: true) { _, active in
        // Keep the last rendered content while loading the saved terminal summary.
        if let active, active.id == workoutID { terminal = active }
      }
      .toolbarVisibility(session?.phase == .resting ? .hidden : .visible, for: .navigationBar)
      .navigationTitle(
        session?.phase == .completed
          ? "Workout Complete"
          : session?.phase == .cancelled ? "Workout Canceled" : session?.name ?? "Workout"
      )
      .toolbar {
        ToolbarItemGroup(placement: .keyboard) {
          Spacer()
          Button("Dismiss keyboard", systemImage: "keyboard.chevron.compact.down") {
            focused = nil
          }.tint(TrainingStyle.mark)
            .labelStyle(.iconOnly)
        }
        if session?.status == .active {
          ToolbarItem(placement: .topBarTrailing) {
            Menu {
              RepsDestructiveButton("Cancel Workout", systemImage: "stop.fill") {
                confirmCancel = true
              }
            } label: {
              Label("Options", systemImage: "ellipsis")
            }.tint(TrainingStyle.mark)
              .disabled(busy)
          }
        }
      }
      .repsConfirmation(
        "Cancel Workout?", isPresented: $confirmCancel
      ) {
        Button("Cancel Workout", role: .destructive) {
          perform { try await store.cancelWorkout(id: workoutID) }
        }
        Button("Cancel", role: .cancel) {}
      } message: {
        Text("Recorded sets will remain in history. The rest timer will stop.")
      }
      .alert(
        "Action Not Saved",
        isPresented: Binding(get: { actionError != nil }, set: { if !$0 { actionError = nil } })
      ) {
        Button("OK", role: .cancel) { actionError = nil }
      } message: {
        Text(actionError ?? "")
      }
      .sheet(item: $loadSelection) { selection in
        LoadPicker(
          loads: store.loadChoices(retaining: selection.selected, for: selection.exercise),
          selected: selection.selected,
          onClose: { loadSelection = nil },
          onSelect: selection.onSelect)
      }
      .sheet(item: $correcting) { set in
        if let exercise = session?.exercises.first(where: {
          $0.sets.contains(where: { $0.id == set.id })
        }) {
          SetCorrectionEditor(workoutID: workoutID, exerciseID: exercise.id, set: set)
        }
      }
      .task(id: store.workouts.active?.id == workoutID) {
        if store.workouts.active?.id != workoutID { await loadTerminal() }
      }
  }

  private var sessionContent: some View {
    Group {
      if let session {
        switch session.phase {
        case .skills:
          if let practice = session.currentSkill {
            SkillPracticeContent(practice: practice).id(practice.id)
          }
        case .support:
          WorkoutSupportFlowView(workout: session).id(session.currentSupport?.id)
        case .resting where session.isSupportRest:
          WorkoutSupportFlowView(workout: session).id(session.rest?.id)
        case .completed, .cancelled:
          WorkoutSummaryList(workout: session, showsProgression: true)
            .transition(.opacity)
        default:
          if let exercise = session.currentExercise {
            List {
              Section {
                VStack(alignment: .leading, spacing: 8) {
                  let index = session.exercises.firstIndex(where: { $0.id == exercise.id }) ?? 0
                  Text("Exercise \(index + 1) of \(session.exercises.count)")
                    .trainingHeader()
                  Text(exercise.definition.displayName).font(TrainingStyle.title)
                    .contentTransition(.opacity)
                    .accessibilityAddTraits(.isHeader)
                  ProgressView(
                    value: Double(session.exercises.reduce(0) { $0 + $1.sets.count }),
                    total: Double(session.exercises.reduce(0) { $0 + $1.definition.setCount })
                  ).tint(.white).padding(.vertical, 4).accessibilityLabel("Workout sets completed")
                  Text(TrainingLabels.target(exercise.definition))
                    .font(.subheadline).foregroundStyle(.secondary)
                  if exercise.definition.tracking == .duration {
                    WorkoutSetProgress(exercise: exercise)
                  }
                  WorkoutGoalLabel(exercise: exercise)
                }
                .environment(\.colorScheme, .dark)
                .trainingSpotlight()
              }
              if exercise.definition.tracking == .repetitions {
                setLog(for: session, exercise: exercise)
              }
              switch session.phase {
              case .readySet:
                if exercise.definition.tracking == .duration {
                  TimedSetPreparation(
                    workout: session, exercise: exercise, busy: busy, focused: $focused
                  ).id("\(exercise.id)-\(exercise.definition.variantID)-\(exercise.sets.count)")
                }
              case .countdown, .activeSet:
                if exercise.definition.tracking == .duration {
                  WorkoutTimedSetView(
                    workout: session, exercise: exercise, busy: busy,
                    cancel: {
                      perform {
                        try await store.cancelSetCountdown(workout: session, exercise: exercise)
                      }
                    },
                    finish: {
                      perform {
                        try await store.finishTimedSet(workout: session, exercise: exercise)
                      }
                    }
                  ).id("\(exercise.id)-\(exercise.definition.variantID)-\(exercise.sets.count)")
                }
              case .completedSet:
                StoppedTimedSetForm(workout: session, exercise: exercise)
                  .id("\(exercise.id)-\(exercise.definition.variantID)-\(exercise.sets.count)")
              case .resting:
                if let message = store.liveActivityMessage {
                  Section {
                    Text(message).foregroundStyle(.secondary)
                    Button("Retry Live Activity") {
                      Task { await store.refreshLiveActivity(retry: true) }
                    }
                  }
                }
              case .feeling:
                WorkoutEffortForm(workout: session, exercise: exercise).id(
                  exercise.definition.variantID)
              case .skills, .support, .completed, .cancelled: EmptyView()
              }
              if exercise.canChangeVariant {
                WorkoutVariantPicker(workout: session, exercise: exercise)
              }
              Section {
                if exercise.definition.tracking == .duration {
                  if !exercise.sets.isEmpty {
                    DisclosureGroup("Recorded Sets (\(exercise.sets.count))") {
                      ForEach(exercise.sets) { set in
                        Button {
                          correcting = set
                        } label: {
                          LabeledContent("Set \(set.number)", value: WorkoutLabels.performance(set))
                            .foregroundStyle(.primary)
                        }.buttonStyle(.plain)
                          .accessibilityHint("Edit this recorded set")
                      }
                    }
                  }
                  PreviousPerformanceRow(
                    exerciseID: exercise.definition.id, workoutID: workoutID,
                    variantID: exercise.definition.variantID
                  )
                  .id(exercise.definition.variantID)
                }
              }
              SessionOverview(session: session, current: exercise)
              if let error = store.workoutError {
                Section {
                  Text(error).foregroundStyle(.secondary)
                  Button("Try Again") { Task { await store.refreshWorkouts() } }
                }
              }
            }
            .id(exercise.id)
            .modifier(RestBackdrop(active: session.phase == .resting))
            .safeAreaInset(edge: .bottom) {
              if session.phase == .resting, let rest = session.rest {
                RestBar(rest: rest, nextSet: exercise.sets.count + 1) { action in
                  perform { try await store.changeRest(id: rest.id, action: action) }
                }.disabled(busy)
              }
            }
            .repsAnimation(value: session.phase)
            .repsAnimation(value: exercise.id)
            .trainingList()
            .contentMargins(.top, 8, for: .scrollContent)
            .scrollDismissesKeyboard(.interactively)
          }
        }
      } else if let loadError {
        ContentUnavailableView {
          Label("Workout Unavailable", systemImage: "exclamationmark.triangle")
        } description: {
          Text(loadError)
        } actions: {
          Button("Try Again") { Task { await loadTerminal() } }
        }
      } else {
        ProgressView("Loading…")
      }
    }
  }

  private func setLog(for workout: WorkoutSession, exercise: WorkoutExercise) -> some View {
    SetLog(
      workout: workout, exercise: exercise, focused: $focused,
      chooseLoad: { load, onSelect in
        loadSelection = LoadSelection(
          exercise: exercise.definition, selected: load, onSelect: onSelect)
      },
      correct: { correcting = $0 }
    )
    .id([exercise.id, exercise.definition.variantID])
  }

  private func perform(_ operation: @escaping @MainActor () async throws -> Void) {
    guard !busy else { return }
    busy = true
    Task {
      defer { busy = false }
      do { try await operation() } catch { actionError = error.localizedDescription }
    }
  }

  private func loadTerminal() async {
    do {
      terminal = try await store.workout(id: workoutID)
      loadError = nil
    } catch { loadError = error.localizedDescription }
  }
}
