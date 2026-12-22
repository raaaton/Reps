import RepsCore
import SwiftUI

struct BackpackPreparation: View {
  let snapshot: TrainingSnapshot
  let assignments: [ExerciseWorkoutTarget]
  @Binding var overrides: [String: AvailableLoad]

  var body: some View {
    Section {
      ForEach(assignments) { assignment in
        let key = assignment.assignmentID
        VStack(alignment: .leading, spacing: 6) {
          ExerciseGoalRow(
            exercise: assignment.exercise, scheduleID: assignment.schedule.id,
            assignmentID: key, showsName: true)
          WeightSelectionRow(
            selection: Binding(
              get: { assignment.preparedLoad(in: snapshot, overrides: overrides) },
              set: { overrides[key] = $0 }),
            exercise: assignment.exercise, title: "This workout")
          if overrides[key] != nil {
            Button("Use Planned Weight", systemImage: "arrow.uturn.backward") {
              overrides[key] = nil
            }.buttonStyle(.borderless).font(.subheadline)
          }
        }.padding(.vertical, 6)
      }
    } header: {
      Text("Exercises & Loads")
    } footer: {
      Text("Tap an exercise to edit its goal. Choose a weight below it for this session only.")
    }
  }
}
