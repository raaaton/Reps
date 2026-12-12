import RepsCore
import SwiftUI

struct SessionOverview: View {
  let session: WorkoutSession
  let current: WorkoutExercise
  var body: some View {
    if let index = session.exercises.firstIndex(where: { $0.id == current.id }) {
      let remaining = session.exercises.dropFirst(index + 1)
      if !remaining.isEmpty {
        Section("Up Next") {
          ForEach(remaining) { exercise in
            VStack(alignment: .leading, spacing: 4) {
              Text(exercise.definition.displayName).font(.headline)
              if let goal = exercise.goal {
                GoalDescription(goal: goal).font(.subheadline).foregroundStyle(.secondary)
              } else {
                Text(TrainingLabels.target(exercise.definition)).font(.subheadline).foregroundStyle(
                  .secondary)
              }
            }
          }
        }
      }
      if index > 0 {
        Section("Completed") {
          ForEach(session.exercises.prefix(index)) { exercise in
            DisclosureGroup {
              ForEach(exercise.sets) { set in
                LabeledContent("Set \(set.number)", value: WorkoutLabels.performance(set))
              }
              if let code = exercise.feelingTenths {
                RecordedEffortRow(code: code, tracking: exercise.definition.tracking)
              }
            } label: {
              Label(exercise.definition.displayName, systemImage: "checkmark.circle.fill")
            }
          }
        }
      }
    }
  }
}

struct RestBar: View {
  @Environment(\.dynamicTypeSize) private var size
  let rest: WorkoutRest
  let nextSet: Int
  let action: (RestAction) -> Void
  private var paused: Bool { rest.status == .paused }
  var body: some View {
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
      : AnyLayout(HStackLayout(spacing: 12))
    layout {
      VStack(alignment: .leading, spacing: 0) {
        Text(paused ? "Paused · Set \(nextSet) next" : "Rest · Set \(nextSet) next")
          .font(.subheadline).foregroundStyle(.secondary)
        TimelineView(.periodic(from: .now, by: 1)) { context in
          let ms = rest.remaining(at: Int(context.date.timeIntervalSince1970 * 1000))
          let seconds = ms / 1000 + (ms % 1000 == 0 ? 0 : 1)
          Text(WorkoutLabels.time(seconds * 1000)).monospacedDigit().font(.title.bold())
            .accessibilityLabel("Rest remaining").accessibilityValue("\(seconds) seconds")
        }
      }.frame(maxWidth: .infinity, alignment: .leading)
      HStack(spacing: 12) {
        Button(paused ? "Resume" : "Pause", systemImage: paused ? "play.fill" : "pause.fill") {
          action(paused ? .resume : .pause)
        }.labelStyle(.iconOnly).buttonBorderShape(.circle).buttonStyle(.bordered)
        Button("Skip", systemImage: "forward.end.fill") { action(.skip) }
          .buttonStyle(.bordered).accessibilityLabel("Skip rest")
      }.controlSize(.large)
    }.padding(.horizontal, 20).padding(.vertical, 10).background(.bar)
  }
}

struct RestBackdrop: ViewModifier {
  let active: Bool

  func body(content: Content) -> some View {
    content
      .allowsHitTesting(!active)
      .accessibilityHidden(active)
      .overlay {
        if active {
          Color.black.opacity(0.5).ignoresSafeArea(edges: .top)
            .accessibilityHidden(true)
        }
      }
  }
}
