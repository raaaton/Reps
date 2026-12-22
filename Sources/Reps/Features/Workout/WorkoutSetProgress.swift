import RepsCore
import SwiftUI

struct WorkoutSetProgress: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  let exercise: WorkoutExercise

  private var total: Int { exercise.definition.setCount }
  private var completed: Int { exercise.sets.count }

  var body: some View {
    Group {
      // Avoid producing an unbounded number of views for an unusually large objective.
      if total <= 12 {
        ViewThatFits(in: .horizontal) {
          HStack(spacing: 10) {
            ForEach(0..<total, id: \.self) { index in
              Image(systemName: index < completed ? "checkmark.circle.fill" : "circle.fill")
                .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
                .foregroundStyle(
                  index < completed ? TrainingStyle.mark : Color.secondary)
            }
          }
          .font(.title3).fixedSize()
          bar
        }
      } else {
        bar
      }
    }
    .repsAnimation(value: completed)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Recorded Sets")
    .accessibilityValue("\(completed) of \(total)")
  }

  private var bar: some View {
    ProgressView(value: Double(completed), total: Double(total))
  }
}

struct ExerciseHeading: View {
  let session: WorkoutSession
  let exercise: WorkoutExercise

  var body: some View {
    let index = session.exercises.firstIndex(where: { $0.id == exercise.id }) ?? 0
    let completed = session.exercises.reduce(0) { $0 + $1.sets.count }
    let count = session.exercises.reduce(0) { $0 + $1.definition.setCount }
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("Exercise \(index + 1) of \(session.exercises.count)")
        Spacer()
        Text("\(completed)/\(count) sets").monospacedDigit()
      }.trainingHeader()
      ProgressView(value: Double(completed), total: Double(max(1, count)))
        .accessibilityLabel("Workout sets completed")
      Text(exercise.definition.displayName).font(TrainingStyle.title).accessibilityAddTraits(
        .isHeader)
      Text(TrainingLabels.target(exercise.definition)).font(.subheadline).foregroundStyle(
        .secondary)
      if exercise.definition.tracking == .duration {
        WorkoutSetProgress(exercise: exercise)
      }
      WorkoutGoalLabel(exercise: exercise)
    }.padding(.vertical, 6)
  }
}
