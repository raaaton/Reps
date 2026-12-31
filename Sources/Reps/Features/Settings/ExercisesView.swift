import RepsCore
import SwiftUI

extension TrainingExercise {
  static func newExercise() -> TrainingExercise {
    TrainingExercise(
      id: UUID().uuidString, name: "", tracking: .repetitions,
      setCount: 4, minimumReps: 8, maximumReps: 12, durationSeconds: nil, isEnabled: true)
  }
}

struct ExercisesView: View {
  @EnvironmentObject private var store: TrainingStore
  @State private var editing: TrainingExercise?
  @State private var deleting: TrainingExercise?
  @State private var busy = false
  @State private var error: String?
  @StateObject private var exerciseOrder = ExerciseOrderEditor()

  var body: some View {
    TrainingContent { snapshot in
      let exercises = exerciseOrder.displayed(snapshot.exercises)
      List {
        Section {
          ForEach(exercises) { exercise in
            Button {
              editing = exercise
            } label: {
              TrainingListRow(
                title: exercise.name,
                subtitle: exercise.isEnabled
                  ? TrainingLabels.metric(exercise) + (exercise.barEnabled == true ? " · Bar" : "")
                  : "Disabled")
            }
            .buttonStyle(.plain)
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
              Button("Archive", systemImage: "archivebox") { deleting = exercise }
                .labelStyle(.titleAndIcon)
                .buttonStyle(.automatic)
            }
            .contextMenu {
              Button("Edit", systemImage: "pencil") { editing = exercise }
              Button("Archive", systemImage: "archivebox") { deleting = exercise }
            }
            .moveDisabled(exerciseOrder.saving || busy)
          }
          .onMove { source, destination in
            exerciseOrder.move(from: source, to: destination, exercises: exercises, store: store)
          }
          if snapshot.exercises.isEmpty {
            ContentUnavailableView(
              "No Exercises", systemImage: "figure.strengthtraining.traditional",
              description: Text("Add an exercise with the + button."))
          }
        } footer: {
          Text(
            "Set counts and progressions are chosen per workout in Program."
          )
        }
      }
      .id(snapshot.exercises.map(\.id).sorted())
      .disabled(busy || exerciseOrder.saving)
      .sheet(item: $editing) { exercise in
        NavigationStack {
          ExerciseEditor(
            exercise: exercise, isNew: !snapshot.exercises.contains { $0.id == exercise.id })
        }
      }
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button("Add Exercise", systemImage: "plus") {
            editing = .newExercise()
          }.tint(TrainingStyle.mark)
            .disabled(busy)
        }
      }
      .repsConfirmation(
        "Archive This Exercise?",
        isPresented: Binding(
          get: { deleting != nil }, set: { if !$0 { deleting = nil } }
        ), presenting: deleting
      ) { exercise in
        Button("Archive Exercise") { archive(exercise) }
        Button("Cancel", role: .cancel) { deleting = nil }
      } message: { exercise in
        Text(archiveMessage(exercise, snapshot: snapshot))
      }
      .alert(
        "Unable to Archive",
        isPresented: Binding(
          get: { error != nil }, set: { if !$0 { error = nil } }
        )
      ) {
        Button("OK", role: .cancel) {}
      } message: {
        Text(error ?? "")
      }
    }
    .trainingList()
    .navigationTitle("Exercises")
    .modifier(ExerciseOrderControls(editor: exerciseOrder))
  }

  private func archiveMessage(_ exercise: TrainingExercise, snapshot: TrainingSnapshot) -> String {
    var message = "“\(exercise.name)” will be archived."
    message += " Its results will remain in Progress → Archived Exercises."
    let affected = snapshot.schedules.filter { $0.containsExercise(exercise.id) }
    if !affected.isEmpty {
      message +=
        "\n\nIt will be removed from these workouts: \(affected.map(\.name).joined(separator: ", "))."
    }
    let emptied = snapshot.schedulesEmptied(removingExerciseID: exercise.id)
    if !emptied.isEmpty {
      message +=
        "\n\nThese workouts will have no active exercises and will be disabled: \(emptied.map(\.name).joined(separator: ", "))."
    }
    return message
  }

  private func archive(_ exercise: TrainingExercise) {
    busy = true
    Task {
      defer { busy = false }
      do { try await store.archiveExercise(id: exercise.id) } catch {
        self.error = error.localizedDescription
      }
    }
  }
}

struct ExerciseEditor: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var store: TrainingStore
  @State private var draft: TrainingExercise
  @State private var minimum: String
  @State private var maximum: String
  @State private var duration: String
  @State private var bodyWeightPercentage: String
  @State private var newBarWeight = ""
  @State private var editingBar = false
  @State private var editingHandle = false
  @State private var saving = false
  @State private var error: String?
  let isNew: Bool
  let onSaved: ((TrainingExercise) -> Void)?

  init(exercise: TrainingExercise, isNew: Bool, onSaved: ((TrainingExercise) -> Void)? = nil) {
    self.onSaved = onSaved
    _draft = State(initialValue: exercise)
    _minimum = State(initialValue: String(exercise.minimumReps ?? 8))
    _maximum = State(initialValue: String(exercise.maximumReps ?? 12))
    _duration = State(initialValue: exercise.durationSeconds.map(String.init) ?? "")
    _bodyWeightPercentage = State(initialValue: String(exercise.bodyWeightPercentage ?? 0))
    self.isNew = isNew
  }

  @State private var loadedRange = false

  private var repetitionSource: ExerciseVariant? {
    guard case .ready(let snapshot) = store.phase else { return nil }
    return snapshot.variants.first {
      $0.exerciseID == draft.id && $0.tracking == .repetitions && !$0.isArchived
    }
  }

  private var hasRepetitions: Bool {
    isNew ? draft.tracking == .repetitions : repetitionSource != nil
  }

  var body: some View {
    Form {
      Section {
        TextField("Exercise Name", text: $draft.name)
        Toggle("Exercise Enabled", isOn: $draft.isEnabled)
      }
      Section {
        LabeledContent("Body Weight %") {
          TextField("0", text: $bodyWeightPercentage)
            .keyboardType(.numberPad)
            .multilineTextAlignment(.trailing)
            .accessibilityLabel("Body weight percentage")
        }
      } footer: {
        Text(
          "Uses the weigh-in closest to each workout date. Applies to existing history and all progressions."
        )
      }
      Section {
        Picker(
          "Equipment",
          selection: Binding(
            get: { draft.dumbbellMode != nil },
            set: { useDumbbells in
              draft.dumbbellMode = useDumbbells ? .pair : nil
              if useDumbbells { draft.barEnabled = nil }
            })
        ) {
          Text("Backpack and/or Bar").tag(false)
          Text("Dumbbells").tag(true)
        }
        if draft.dumbbellMode != nil {
          Toggle(
            "Single Dumbbell",
            isOn: Binding(
              get: { draft.dumbbellMode == .single },
              set: { draft.dumbbellMode = $0 ? .single : .pair }))
          Button {
            editingHandle = true
          } label: {
            LabeledContent(
              "Handle Weight",
              value: handleWeight.map { "\(WorkoutLabels.weight($0)) kg" } ?? "Set Weight")
          }
          .sheet(isPresented: $editingHandle) {
            EquipmentWeightEditor(title: "Dumbbell Handle", grams: handleWeight) {
              try await store.saveHandleWeight(grams: $0)
            }
          }
        } else {
          Toggle(
            "Use Bar", systemImage: "dumbbell",
            isOn: Binding(
              get: { draft.barEnabled == true }, set: { draft.barEnabled = $0 ? true : nil }))
          if draft.barEnabled == true {
            if let grams = barWeight {
              Button {
                editingBar = true
              } label: {
                LabeledContent("Shared Bar Weight", value: "\(WorkoutLabels.weight(grams)) kg")
                  .frame(minHeight: 44).contentShape(Rectangle())
              }
              .sheet(isPresented: $editingBar) {
                EquipmentWeightEditor(title: "Shared Bar", grams: grams) {
                  try await store.saveBarWeight(grams: $0)
                }
              }
            } else {
              LabeledContent("Bar Weight (kg)") {
                TextField("Required", text: $newBarWeight)
                  .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                  .accessibilityLabel("Bar weight in kilograms")
              }
            }
          }
        }
      } footer: {
        if draft.dumbbellMode == .pair {
          Text("Weight is shown per dumbbell. Progression uses the total.")
        } else if draft.barEnabled == true {
          Text(
            "The bar is included in each load. Saving its weight updates all exercises using it immediately."
          )
        }
      }
      if !isNew {
        Section {
          NavigationLink {
            ExerciseVariantsView(exercise: draft)
          } label: {
            Label("Progressions", systemImage: "list.bullet.indent")
          }
        }
      }
      if isNew {
        Section("Base Progression") {
          Picker("Metric", selection: $draft.tracking) {
            Text("Repetitions").tag(TrackingMode.repetitions)
            Text("Duration").tag(TrackingMode.duration)
          }
          if draft.tracking == .duration {
            LabeledContent("Seconds per Set") {
              TextField("Untimed", text: $duration).keyboardType(.numberPad).multilineTextAlignment(
                .trailing
              )
              .accessibilityLabel("Seconds per set, optional")
            }
            Text("Leave the duration blank to time each set without a target.")
              .font(.footnote).foregroundStyle(.secondary)
          }
        }
      }
      if hasRepetitions {
        Section {
          LabeledContent("Minimum Repetitions") {
            TextField("8", text: $minimum).keyboardType(.numberPad).multilineTextAlignment(
              .trailing
            )
            .accessibilityLabel("Minimum Repetitions")
          }
          LabeledContent("Maximum Repetitions") {
            TextField("12", text: $maximum).keyboardType(.numberPad).multilineTextAlignment(
              .trailing
            )
            .accessibilityLabel("Maximum Repetitions")
          }
        } header: {
          Text("Repetitions per Set")
        } footer: {
          Text("Applies to all repetition progressions of this exercise.")
        }
      }
      if case .ready(let snapshot) = store.phase {
        ExerciseRestFields(seconds: $draft.restOverride, defaultSeconds: snapshot.restSeconds)
      }
    }
    .onAppear {
      if !loadedRange, let source = repetitionSource {
        minimum = String(source.minimumReps ?? 8)
        maximum = String(source.maximumReps ?? 12)
        loadedRange = true
      }
    }
    .disabled(saving)
    .navigationTitle(isNew ? "New Exercise" : "Edit Exercise")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Cancel", systemImage: "xmark") { dismiss() }.tint(TrainingStyle.mark).labelStyle(
          .iconOnly
        ).disabled(saving)
      }
      ToolbarItem(placement: .confirmationAction) {
        RepsConfirmationButton(title: "Save") {
          save()
        }.labelStyle(.iconOnly).disabled(saving)
      }
    }
    .interactiveDismissDisabled(saving)
    .alert(
      "Unable to Save",
      isPresented: Binding(
        get: { error != nil }, set: { if !$0 { error = nil } }
      )
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(error ?? "")
    }
  }

  private var handleWeight: Int? {
    guard case .ready(let snapshot) = store.phase else { return nil }
    return snapshot.handleWeightGrams
  }

  private var barWeight: Int? {
    guard case .ready(let snapshot) = store.phase else { return nil }
    return snapshot.barWeightGrams
  }

  private func save() {
    do {
      var exercise = draft
      var grams: Int?
      if exercise.barEnabled == true, barWeight == nil {
        guard let value = try? WorkoutWeight.grams(newBarWeight), value > 0 else {
          throw TrainingError.invalid("Enter a positive bar weight in kilograms.")
        }
        grams = value
      }
      let percentage = bodyWeightPercentage.trimmingCharacters(in: .whitespacesAndNewlines)
      guard let value = Int(percentage.isEmpty ? "0" : percentage), (0...100).contains(value) else {
        throw TrainingError.invalid("Enter a body weight percentage from 0 to 100.")
      }
      exercise.bodyWeightPercentage = value == 0 ? nil : value
      switch exercise.tracking {
      case .repetitions:
        exercise.minimumReps = Int(minimum)
        exercise.maximumReps = Int(maximum)
      case .duration:
        let value = duration.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty, Int(value) == nil {
          throw TrainingError.invalid("Enter a duration in seconds, or leave it blank.")
        }
        exercise.durationSeconds = Int(value)
      }
      if !isNew, case .ready(let snapshot) = store.phase,
        let latest = snapshot.exercises.first(where: { $0.id == draft.id })
      {
        exercise.tracking = latest.tracking
        exercise.durationSeconds = latest.durationSeconds
      }
      let range: ClosedRange<Int>?
      if hasRepetitions {
        guard let low = Int(minimum), let high = Int(maximum), low > 0, high >= low else {
          throw TrainingError.invalid("Enter a positive minimum and a maximum at least as large.")
        }
        range = low...high
        if exercise.tracking == .repetitions {
          exercise.minimumReps = low
          exercise.maximumReps = high
        }
      } else {
        range = nil
      }
      let validated = try exercise.validated()
      saving = true
      Task {
        defer { saving = false }
        do {
          try await store.saveExercise(validated, newBarWeight: grams, repetitionRange: range)
          onSaved?(validated)
          dismiss()
        } catch { self.error = error.localizedDescription }
      }
    } catch { self.error = error.localizedDescription }
  }
}
