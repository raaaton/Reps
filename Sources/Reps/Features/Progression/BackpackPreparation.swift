import RepsCore
import SwiftUI

struct BackpackPreparation: View {
  @EnvironmentObject private var store: TrainingStore
  let exercises: [TrainingExercise]
  let goals: [ExerciseGoal]
  @Binding var overrides: [String: AvailableLoad]
  var body: some View {
    Section {
      ForEach(exercises) { exercise in
        DisclosureGroup(exercise.name) {
          let planned = goals.first { $0.definition.id == exercise.id }?.load ?? .bodyweight
          let selected = overrides[exercise.id] ?? store.equipmentLoad(planned, for: exercise)
          WeightSelectionRow(
            selection: Binding(get: { selected }, set: { overrides[exercise.id] = $0 }),
            exercise: exercise)
          if selected.grams == 0 { Text("No added weight needed.").foregroundStyle(.secondary) }
          ForEach(selected.components) { component in
            LabeledContent(
              component.displayName, value: "\(WorkoutLabels.weight(component.grams)) kg")
          }
        }
      }
    } header: {
      Text("Prepare Added Weight")
    } footer: {
      Text(
        "Check the items for each load. Choosing another load here affects only this workout; your usual goal stays unchanged."
      )
    }
  }
}
