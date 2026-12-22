import RepsCore
import SwiftUI

enum WorkoutInputField: Hashable { case repetitions, weight }

// A timed set stopped before choosing a load in an older version.
struct StoppedTimedSetForm: View {
  @EnvironmentObject private var store: TrainingStore
  let workout: WorkoutSession
  let exercise: WorkoutExercise
  @State private var selected: AvailableLoad?
  @State private var saving = false
  @State private var error: String?

  private var frozen: AvailableLoad? {
    exercise.setWeightGrams.map {
      AvailableLoad(grams: $0, components: exercise.setComponents ?? [])
    }
  }
  private var load: AvailableLoad {
    frozen ?? selected
      ?? WorkoutInputDefaults.load(for: exercise, available: store.loads(for: exercise.definition))
  }
  var body: some View {
    Section {
      if let end = exercise.setEndedAt, let start = exercise.setStartedAt {
        WorkoutTimerDisplay(value: WorkoutLabels.time(end - start), label: "Set duration")
      }
      if let frozen {
        LabeledContent("Added Weight", value: "\(WorkoutLabels.weight(frozen.grams)) kg")
      } else {
        WeightSelectionRow(
          selection: Binding(get: { load }, set: { selected = $0 }), exercise: exercise.definition)
      }
      Button {
        guard !saving else { return }
        saving = true
        Task {
          defer { saving = false }
          do {
            try await store.recordSet(
              workout: workout, exercise: exercise, repetitions: nil, weightGrams: load.grams,
              load: load)
          } catch { self.error = error.localizedDescription }
        }
      } label: {
        WorkoutActionLabel(title: "Save Set", systemImage: "checkmark", isWorking: saving)
      }
      .trainingAction().controlSize(.large)
      .disabled(frozen == nil && !store.isLoadAvailable(load, for: exercise.definition))
      if let error { Text(error) }
    }.disabled(saving)
  }
}

struct WorkoutEffortForm: View {
  @EnvironmentObject private var store: TrainingStore
  let workout: WorkoutSession
  let exercise: WorkoutExercise
  @State private var effort: Int?
  @State private var saving = false
  @State private var error: String?

  @State private var decision: ExerciseLoadGoalDecision?
  @State private var showDecision = false

  var body: some View {
    Group {
      Section {
        ReserveChoices(tracking: exercise.definition.tracking, selection: $effort)
        if let effort {
          ProgressionResult(
            assessment: Progression.assess(
              target: exercise.definition, previous: exercise,
              loads: store.loads(for: exercise.definition), feelingTenths: effort)
          )
          .font(.subheadline)
        }
      } footer: {
        Text(WorkoutEffortPicker.prompt(for: exercise.definition.tracking))
      }
      .disabled(saving)
      Section {
        Button {
          guard !saving, let tenths = effort else { return }
          saving = true
          Task {
            defer { saving = false }
            do {
              if let proposal = try await store.exerciseLoadGoalDecision(
                workout: workout, exercise: exercise, tenths: tenths)
              {
                decision = proposal
                showDecision = true
              } else {
                try await store.saveFeeling(workout: workout, exercise: exercise, tenths: tenths)
              }
            } catch { self.error = error.localizedDescription }
          }
        } label: {
          WorkoutActionLabel(
            title: saving
              ? "Saving…"
              : workout.exercises.last?.id == exercise.id
                ? (workout.support?.steps.contains { $0.kind == .stretch && $0.completedAt == nil }
                  == true ? "Continue to Stretching" : "Finish Workout")
                : "Next Exercise",
            systemImage: "checkmark", isWorking: saving
          )
        }
        .trainingAction().controlSize(.large)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
      }
      .disabled(saving || effort == nil)
      .repsConfirmation(
        "Update Next Workout Goal?", isPresented: $showDecision, presenting: decision
      ) { captured in
        Button("Update Goal") { resolve(captured, update: true) }
        Button("Keep Current Goal", role: .cancel) { resolve(captured, update: false) }
      } message: { captured in
        let goal = captured.suggestion.goal
        let target = WorkoutLabels.goalTarget(goal)
        Text(
          "\(goal.definition.name)\n\(target) · \(WorkoutLabels.weight(goal.load.grams)) kg added\n\nUpdate this goal for your next workout, or keep your current goal."
        )
      }
      .alert(
        "Reserve Not Saved",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK", role: .cancel) { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
  }
  private func resolve(_ captured: ExerciseLoadGoalDecision, update: Bool) {
    guard !saving else { return }
    saving = true
    Task {
      defer { saving = false }
      do {
        try await store.resolveExerciseLoadGoal(captured, update: update)
        decision = nil
      } catch { self.error = error.localizedDescription }
    }
  }

}

struct PreviousPerformanceRow: View {
  @EnvironmentObject private var store: TrainingStore
  let exerciseID: String
  let workoutID: String
  var variantID: String? = nil
  @State private var performance: WorkoutExercise?
  @State private var loading = true
  @State private var error: String?

  var body: some View {
    DisclosureGroup("Previous Result") {
      if let performance {
        ForEach(performance.sets) { set in
          LabeledContent("Set \(set.number)", value: WorkoutLabels.performance(set))
        }
        if let feeling = performance.feelingTenths {
          RecordedEffortRow(code: feeling, tracking: performance.definition.tracking)
        }
      } else if let error {
        Text(error).foregroundStyle(.secondary)
      } else if loading {
        ProgressView()
      } else {
        Text("No Previous Result").foregroundStyle(.secondary)
      }
    }
    .task(id: [variantID ?? "", String(store.historyRevision)]) {
      loading = true
      error = nil
      performance = nil
      do {
        let result = try await store.previousPerformance(
          exerciseID: exerciseID, excludingWorkoutID: workoutID, variantID: variantID)
        guard !Task.isCancelled else { return }
        performance = result
      } catch {
        guard !Task.isCancelled else { return }
        self.error = error.localizedDescription
      }
      loading = false
    }
  }
}

struct WorkoutTimerDisplay: View {
  let value: String
  let label: String
  @ScaledMetric(relativeTo: .largeTitle) private var size = 82.0
  @Environment(\.verticalSizeClass) private var height

  var body: some View {
    Text(value)
      .font(.system(size: min(size, height == .compact ? 54 : 118), weight: .bold))
      .tracking(-2)
      .monospacedDigit().minimumScaleFactor(0.32).lineLimit(1)
      .frame(maxWidth: .infinity).padding(.vertical, 4)
      .accessibilityLabel(label).accessibilityValue(value)
  }
}

private struct ReserveChoices: View {
  let tracking: TrackingMode
  @Binding var selection: Int?
  @Environment(\.dynamicTypeSize) private var size

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(tracking == .repetitions ? "Reps in Reserve" : "Time in Reserve").font(.headline)
      LazyVGrid(
        columns: Array(repeating: GridItem(.flexible()), count: size.isAccessibilitySize ? 1 : 2)
      ) {
        ForEach(WorkoutRIR.allCases, id: \.self) { value in
          let selected = selection == value.code
          Button {
            selection = value.code
          } label: {
            HStack {
              Text(WorkoutLabels.reserve(value, tracking: tracking)).font(.headline)
              if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(selected ? TrainingStyle.paper : TrainingStyle.mark)
            .background(
              selected ? TrainingStyle.mark : TrainingStyle.surface, in: .rect(cornerRadius: 14)
            )
            .contentShape(Rectangle())
          }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
        }
      }
    }
  }
}
