import RepsCore
import SwiftUI

struct BackpackPreparation: View {
  @EnvironmentObject private var store: TrainingStore
  let assignments: [ExerciseWorkoutTarget]
  @Binding var overrides: [String: AvailableLoad]
  var body: some View {
    Section {
      ForEach(assignments) { assignment in
        let exercise = assignment.exercise
        let id = assignment.assignmentID
        DisclosureGroup(exercise.displayName) {
          let planned = assignment.goal?.load ?? .bodyweight
          let selected = overrides[id] ?? store.equipmentLoad(planned, for: exercise)
          WeightSelectionRow(
            selection: Binding(get: { selected }, set: { overrides[id] = $0 }),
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
