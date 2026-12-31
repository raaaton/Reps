import RepsCore
import SwiftUI

struct SetCorrectionEditor: View {
  @EnvironmentObject private var store: TrainingStore
  @Environment(\.dismiss) private var dismiss
  let workoutID: String
  let exercise: WorkoutExercise
  @State private var choosing = false
  @State private var picked: AvailableLoad?
  let original: WorkoutSet
  @State private var performance: String
  @State private var weight: String
  @State private var saving = false
  @State private var error: String?
  @FocusState private var focused: Bool
  init(workoutID: String, exercise: WorkoutExercise, set: WorkoutSet) {
    self.workoutID = workoutID
    self.exercise = exercise
    original = set
    _performance = State(
      initialValue: set.repetitions.map(String.init) ?? WorkoutLabels.weight(set.durationMS ?? 0))
    _weight = State(initialValue: WorkoutLabels.weight(set.weightGrams))
  }
  private var composition: AvailableLoad? {
    guard let grams = try? WorkoutWeight.grams(weight) else { return nil }
    if let picked, picked.grams == grams { return picked }
    if grams == original.weightGrams {
      return original.components.map { AvailableLoad(grams: grams, components: $0) }
    }
    return nil
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          LabeledContent(original.repetitions == nil ? "Duration (s)" : "Repetitions") {
            TextField("Value", text: $performance).keyboardType(
              original.repetitions == nil ? .decimalPad : .numberPad
            ).multilineTextAlignment(.trailing).focused($focused)
          }
          LabeledContent(
            exercise.definition.dumbbellMode == .pair
              ? "Total Added Weight (kg)" : "Added Weight (kg)"
          ) {
            TextField("Load", text: $weight).keyboardType(.decimalPad).multilineTextAlignment(
              .trailing
            ).focused($focused)
          }
          Button("Choose from Equipment", systemImage: "backpack") {
            focused = false
            choosing = true
          }
          if let composition, composition.grams > 0 {
            Text(composition.packingList).font(.subheadline).foregroundStyle(.secondary)
          }
        } footer: {
          if composition == nil, (try? WorkoutWeight.grams(weight)) != original.weightGrams {
            Text("A manual weight is recorded without an equipment breakdown.")
          } else {
            Text("Rest, other sets and timestamps stay unchanged.")
          }
        }
      }
      .sheet(isPresented: $choosing) {
        LoadPicker(
          exercise: exercise.definition,
          selected: composition
            ?? AvailableLoad(
              grams: (try? WorkoutWeight.grams(weight)) ?? original.weightGrams, components: [])
        ) { choice in
          picked = choice
          weight = WorkoutLabels.weight(choice.grams)
        }
      }
      .disabled(saving).interactiveDismissDisabled(saving)
      .navigationTitle("Edit Set \(original.number)").navigationBarTitleDisplayMode(
        .inline
      )
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel", systemImage: "xmark") { dismiss() }.tint(TrainingStyle.mark).labelStyle(
            .iconOnly
          ).disabled(
            saving)
        }
        ToolbarItem(placement: .confirmationAction) {
          RepsConfirmationButton(title: "Save") {
            save()
          }.labelStyle(.iconOnly).disabled(saving)
        }
        ToolbarItemGroup(placement: .keyboard) {
          Spacer()
          Button("Dismiss keyboard", systemImage: "keyboard.chevron.compact.down") {
            focused = false
          }.tint(TrainingStyle.mark).labelStyle(.iconOnly)
        }
      }
      .alert(
        "Set Not Updated",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK", role: .cancel) { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
  }
  private func save() {
    guard !saving else { return }
    saving = true
    focused = false
    Task {
      defer { saving = false }
      do {
        let reps = original.repetitions == nil ? nil : Int(performance)
        let duration = original.repetitions == nil ? try WorkoutWeight.grams(performance) : nil
        let grams = try WorkoutWeight.grams(weight)
        try await store.correctSet(
          workoutID: workoutID, exerciseID: exercise.id, original: original, repetitions: reps,
          durationMS: duration, weightGrams: grams, load: composition)
        dismiss()
      } catch { self.error = error.localizedDescription }
    }
  }
}
