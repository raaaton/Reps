import RepsCore
import SportLiveSupport
import SwiftUI

struct SetLog: View {
  @EnvironmentObject private var store: TrainingStore
  @Environment(\.dynamicTypeSize) private var size
  let workout: WorkoutSession
  let exercise: WorkoutExercise
  @FocusState.Binding var focused: WorkoutInputField?
  let chooseLoad: (AvailableLoad, @escaping (AvailableLoad) -> Void) -> Void
  let correct: (WorkoutSet) -> Void
  @State private var previous: WorkoutExercise?
  @State private var referenceError: String?
  @State private var selected: AvailableLoad?
  @State private var input = ""
  @State private var saving = false
  @State private var error: String?

  private var current: Int { exercise.sets.count + 1 }
  private var load: AvailableLoad {
    selected
      ?? WorkoutInputDefaults.load(for: exercise, available: store.loads(for: exercise.definition))
  }
  private var reps: Int? {
    input.isEmpty ? WorkoutInputDefaults.repetitionTarget(for: exercise) : Int(input)
  }
  private var ready: Bool { workout.phase == .readySet || workout.phase == .activeSet }
  private var available: Bool { store.isLoadAvailable(load, for: exercise.definition) }
  private var stacked: Bool { size >= .xxLarge }

  var body: some View {
    Section {
      if !stacked {
        columns {
          Text("Set")
          Text("Previous")
          Text("+ kg")
          Text("Reps")
          Color.clear.frame(height: 1)
        }.font(.caption.weight(.medium)).foregroundStyle(.secondary).accessibilityHidden(true)
      }
      ForEach(1...exercise.definition.setCount, id: \.self) { number in
        let last = previous?.sets.first { $0.number == number }
        let done = number < current ? exercise.sets[number - 1] : nil
        Group {
          if stacked {
            VStack(alignment: .leading, spacing: 6) {
              Text("Set \(number)").font(.headline)
              if let last {
                Text("Previous · \(WorkoutLabels.performance(last))").foregroundStyle(.secondary)
              }
              if let done {
                Button("Edit · \(WorkoutLabels.performance(done))") { correct(done) }
              } else if number == current && ready {
                Button(action: openLoadPicker) {
                  LabeledContent(
                    "Added Weight",
                    value: load.grams == 0 ? "Bodyweight" : "\(WorkoutLabels.weight(load.grams)) kg"
                  )
                }.buttonStyle(.borderless)
                LabeledContent("Reps") { field }
                confirm
              } else {
                Text("Target · \(target(number)) reps")
              }
            }
          } else if let done {
            Button {
              correct(done)
            } label: {
              columns {
                Text("\(number)")
                reference(last)
                Text(weight(done))
                Text(done.repetitions.map(String.init) ?? "–")
                Image(systemName: "checkmark.square.fill").font(.title3).foregroundStyle(.primary)
              }.foregroundStyle(.primary).frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain)
              .accessibilityLabel("Edit set \(number), \(WorkoutLabels.performance(done))")
              .accessibilityValue(last.map { "Previous, \(WorkoutLabels.performance($0))" } ?? "")
          } else if number == current && ready {
            columns {
              Text("\(number)").font(.subheadline.bold()).foregroundStyle(TrainingStyle.paper)
                .frame(width: 26, height: 26).background(TrainingStyle.mark, in: .circle)
              reference(last)
              Button(action: openLoadPicker) {
                Text(WorkoutLabels.weight(load.grams)).fontWeight(.bold).foregroundStyle(.primary)
                  .frame(maxWidth: .infinity, minHeight: 44)
                  .background(.quaternary, in: .rect(cornerRadius: 10))
              }.buttonStyle(.borderless)
                .accessibilityLabel("Added weight").accessibilityValue(
                  "\(WorkoutLabels.weight(load.grams)) kilograms")
              field
              confirm
            }
          } else {
            columns {
              Text("\(number)")
              reference(last)
              Text(WorkoutLabels.weight(load.grams))
              Text(target(number))
              Image(systemName: "square").font(.title3).accessibilityHidden(true)
            }.foregroundStyle(.secondary).frame(minHeight: 36)
              .accessibilityElement(children: .combine).accessibilityHint("Planned set")
          }
        }.monospacedDigit().listRowSeparator(.hidden)
      }
    } footer: {
      if ready && (reps ?? 0) < 1 {
        Text("Enter at least one repetition.")
      } else if ready && !available {
        Text("Load unavailable. Choose the added weight you used.")
      } else if let referenceError {
        Text(referenceError)
      } else if ready {
        Text(
          exercise.definition.barEnabled == true
            ? "Added weight includes the bar." : "0 kg means bodyweight.")
      } else if let code = previous?.feelingTenths {
        HStack {
          Text("Previous")
          RecordedEffortRow(code: code, tracking: exercise.definition.tracking)
        }
      }
    }
    .disabled(saving)
    .task(id: store.historyRevision) {
      do {
        let value = try await store.previousPerformance(
          exerciseID: exercise.definition.id, excludingWorkoutID: workout.id,
          variantID: exercise.definition.variantID, assignmentID: exercise.assignmentID)
        guard !Task.isCancelled else { return }
        previous = value?.definition.tracking == .repetitions ? value : nil
        referenceError = nil
      } catch { if !Task.isCancelled { referenceError = error.localizedDescription } }
    }
    .alert(
      "Set Not Saved", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(error ?? "")
    }
  }

  private func openLoadPicker() {
    focused = nil
    chooseLoad(load) { selected = $0 }
  }

  private func columns<A: View, B: View, C: View, D: View, E: View>(
    @ViewBuilder _ content: () -> TupleView<(A, B, C, D, E)>
  ) -> some View {
    let (a, b, c, d, e) = content().value
    return HStack(spacing: 5) {
      a.frame(width: 26)
      b.frame(maxWidth: .infinity)
      c.frame(maxWidth: .infinity)
      d.frame(maxWidth: .infinity)
      e.frame(width: 44)
    }.font(.subheadline).multilineTextAlignment(.center)
  }

  private func target(_ number: Int) -> String {
    if let targets = exercise.goal?.repetitions, targets.indices.contains(number - 1) {
      return String(targets[number - 1])
    }
    return exercise.definition.minimumReps.map(String.init) ?? "–"
  }
  private func weight(_ set: WorkoutSet) -> String { WorkoutLabels.weight(set.weightGrams) }
  private func reference(_ set: WorkoutSet?) -> some View {
    Text(set.map { "\(weight($0)) × \($0.repetitions.map(String.init) ?? "–")" } ?? "–")
      .font(.caption).foregroundStyle(.secondary)
      .accessibilityLabel(
        set.map { "Previous, \(WorkoutLabels.performance($0))" } ?? "No previous result")
  }
  private var field: some View {
    TextField(target(current), text: $input).multilineTextAlignment(.center)
      .font(.headline).keyboardType(.numberPad).focused($focused, equals: .repetitions)
      .frame(minHeight: 44).background(.quaternary, in: .rect(cornerRadius: 10))
      .accessibilityLabel("Set \(current) repetitions").accessibilityHint(
        "Target \(target(current))")
  }
  private var confirm: some View {
    Button {
      guard !saving, let reps, reps > 0, available else { return }
      let load = load
      saving = true
      focused = nil
      Task {
        defer { saving = false }
        do {
          try await store.recordSet(
            workout: workout, exercise: exercise, repetitions: reps, weightGrams: load.grams,
            load: load)
          input = ""
          selected = nil
        } catch { self.error = error.localizedDescription }
      }
    } label: {
      Group {
        if saving {
          ProgressView()
        } else {
          Image(systemName: "checkmark").font(.headline.bold()).frame(width: 36, height: 36)
            .foregroundStyle(TrainingStyle.paper).background(
              TrainingStyle.mark, in: .rect(cornerRadius: 12))
        }
      }.frame(width: 44, height: 44).contentShape(Rectangle())
    }.buttonStyle(.plain).disabled(!available || (reps ?? 0) < 1 || saving)
      .accessibilityLabel(
        "Log set \(current), \(reps ?? 0) repetitions, \(WorkoutLabels.weight(load.grams)) kilograms added"
      )
  }
}
