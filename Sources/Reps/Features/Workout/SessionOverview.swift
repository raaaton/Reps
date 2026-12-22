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

struct RestStage: View {
  @EnvironmentObject private var store: TrainingStore
  let workout: WorkoutSession
  let rest: WorkoutRest
  let busy: Bool
  let correct: (WorkoutSet) -> Void
  let action: (RestAction) -> Void
  private var paused: Bool { rest.status == .paused }

  var body: some View {
    GeometryReader { frame in
      ScrollView {
        VStack(spacing: 0) {
          VStack(spacing: 12) {
            Text(paused ? "Paused" : "Rest").trainingHeader()
            TimelineView(.periodic(from: .now, by: 1)) { context in
              let ms = rest.remaining(at: Int(context.date.timeIntervalSince1970 * 1000))
              let seconds = ms / 1000 + (ms % 1000 == 0 ? 0 : 1)
              WorkoutTimerDisplay(
                value: WorkoutLabels.time(seconds * 1000), label: "Rest remaining"
              )
              .accessibilityValue("\(seconds) seconds")
            }
            HStack(spacing: 16) {
              Button(paused ? "Resume" : "Pause", systemImage: paused ? "play.fill" : "pause.fill")
              {
                action(paused ? .resume : .pause)
              }.labelStyle(.iconOnly).buttonBorderShape(.circle).buttonStyle(.bordered)
              Button("Skip", systemImage: "forward.end.fill") { action(.skip) }
                .buttonStyle(.bordered).accessibilityLabel("Skip rest")
            }.controlSize(.large).tint(.white).labelStyle(.titleAndIcon).disabled(busy)
          }
          .padding(.horizontal, 20).padding(.vertical, 32)
          .foregroundStyle(.white, Color(white: 0.78))
          .environment(\.colorScheme, .dark)

          VStack(alignment: .leading, spacing: 16) {
            if workout.isSupportRest, let step = workout.currentSupport, step.kind == .warmUp {
              Text("Warm-up · Set \(step.number) of \(step.count)").trainingHeader()
              Text(step.name).font(TrainingStyle.title)
              Text(supportTarget(step)).font(.title2.bold())
            } else if let next = workout.restDestination {
              Text("Up Next · Set \(next.sets.count + 1) of \(next.definition.setCount)")
                .trainingHeader()
              Text(next.definition.displayName).font(TrainingStyle.title)
              let load = WorkoutInputDefaults.load(
                for: next, available: store.loads(for: next.definition))
              if let target = next.goal?.durationTargetMS(forSet: next.sets.count + 1) {
                Text("\(WorkoutLabels.seconds(target)) s · \(load.weightTitle)").font(
                  .title2.bold())
              } else if next.definition.tracking == .repetitions,
                let reps = WorkoutInputDefaults.repetitionTarget(for: next)
              {
                Text("\(reps) reps · \(load.weightTitle)").font(.title2.bold())
              } else {
                Text(
                  TrainingLabels.metric(next.definition, includePerSet: false) + " · "
                    + load.weightTitle
                )
                .font(.title2.bold())
              }
              if !store.isLoadAvailable(load, for: next.definition) {
                Text("Choose a replacement load after rest.").foregroundStyle(.secondary)
              } else if load.grams > 0 {
                Text(load.packingList).foregroundStyle(.secondary)
              }
            }
            if !workout.isSupportRest,
              let source = workout.exercises.first(where: { $0.id == rest.exerciseID }),
              let last = source.sets.last, last.number == rest.afterSet
            {
              Divider()
              Button {
                correct(last)
              } label: {
                HStack {
                  VStack(alignment: .leading, spacing: 5) {
                    Text("Last Set · \(source.definition.displayName)").font(.subheadline)
                      .foregroundStyle(.secondary)
                    Text(WorkoutLabels.performance(last)).font(.headline)
                  }
                  Spacer()
                  Label("Edit", systemImage: "pencil")
                }.frame(minHeight: 48).contentShape(Rectangle())
              }.buttonStyle(.plain).disabled(busy)
            }
            if let message = store.liveActivityMessage {
              Text(message).foregroundStyle(.secondary)
              Button("Retry Live Activity") {
                Task { await store.refreshLiveActivity(retry: true) }
              }
            }
            if let error = store.workoutError {
              Text(error)
              Button("Try Again") { Task { await store.refreshWorkouts() } }
            }
          }
          .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
          .background(
            TrainingStyle.paper,
            in: UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30))
        }.frame(minHeight: frame.size.height, alignment: .top)
      }
      .scrollBounceBehavior(.basedOnSize)
      .background(TrainingStyle.ink.ignoresSafeArea())
    }
  }
}
