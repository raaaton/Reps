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
    Group {
      if ready && current <= exercise.definition.setCount {
        Section {
          VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
              Text("Set \(current) of \(exercise.definition.setCount)").font(.headline)
              Spacer()
              if let last = previous?.sets.first(where: { $0.number == current }) {
                Text("Last · \(WorkoutLabels.performance(last))")
                  .font(.subheadline).foregroundStyle(.secondary)
              }
            }
            let layout =
              stacked
              ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
              : AnyLayout(HStackLayout(alignment: .bottom, spacing: 12))
            layout {
              VStack(alignment: .leading, spacing: 6) {
                Text("Added kg").trainingHeader()
                Button(action: openLoadPicker) {
                  HStack(spacing: 5) {
                    Text(WorkoutLabels.weight(load.displayedGrams)).font(.title2.bold())
                      .minimumScaleFactor(
                        0.65)
                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                  }
                  .frame(maxWidth: .infinity, minHeight: 54)
                  .background(.quaternary, in: .rect(cornerRadius: 14))
                }.buttonStyle(.plain)
                  .accessibilityLabel("Added weight").accessibilityValue(
                    "\(WorkoutLabels.weight(load.displayedGrams)) kilograms")
              }
              VStack(alignment: .leading, spacing: 6) {
                Text("Reps").trainingHeader()
                field
              }
              confirm
            }.monospacedDigit()
            if !available {
              Text("Load unavailable. Choose the added weight you used.")
            } else if (reps ?? 0) < 1 {
              Text("Enter at least one repetition.")
            } else if load.grams > 0 {
              Text(load.packingList).font(.footnote).foregroundStyle(.secondary)
            } else {
              Text("Bodyweight").font(.footnote).foregroundStyle(.secondary)
            }
          }.padding(.vertical, 8)
        }.listRowBackground(TrainingStyle.surface)
      }
      if !exercise.sets.isEmpty || current < exercise.definition.setCount || referenceError != nil {
        Section {
          if let referenceError { Text(referenceError).foregroundStyle(.secondary) }
          ForEach(exercise.sets) { done in
            Button {
              correct(done)
            } label: {
              setLine(number: done.number, value: WorkoutLabels.performance(done), recorded: true)
            }.buttonStyle(.plain).accessibilityHint("Edit this recorded set")
          }
          if current < exercise.definition.setCount {
            ForEach((current + 1)...exercise.definition.setCount, id: \.self) { number in
              setLine(number: number, value: "\(target(number)) reps", recorded: false)
                .foregroundStyle(.secondary)
            }
          }
        } header: {
          Text("Sets")
        } footer: {
          if !ready, let code = previous?.feelingTenths {
            HStack {
              Text("Previous")
              RecordedEffortRow(code: code, tracking: exercise.definition.tracking)
            }
          }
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

  private func setLine(number: Int, value: String, recorded: Bool) -> some View {
    let layout =
      stacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
      : AnyLayout(HStackLayout(spacing: 12))
    return HStack(spacing: 12) {
      Image(systemName: recorded ? "checkmark.circle.fill" : "circle")
        .accessibilityLabel(recorded ? "Recorded" : "Planned")
      layout {
        Text("Set \(number)").font(.subheadline)
        if let last = previous?.sets.first(where: { $0.number == number }) {
          Text("Last · \(WorkoutLabels.performance(last))").font(.caption).foregroundStyle(
            .secondary)
        }
        Text(value).font(.subheadline.weight(.semibold))
          .frame(maxWidth: .infinity, alignment: stacked ? .leading : .trailing)
      }
      if recorded {
        Image(systemName: "pencil").foregroundStyle(.secondary).accessibilityHidden(true)
      }
    }
    .monospacedDigit().frame(minHeight: 44).contentShape(Rectangle())
    .accessibilityElement(children: .combine)
  }

  private func target(_ number: Int) -> String {
    if let targets = exercise.goal?.repetitions, targets.indices.contains(number - 1) {
      return String(targets[number - 1])
    }
    return exercise.definition.minimumReps.map(String.init) ?? "–"
  }
  private var field: some View {
    TextField(
      "Reps", text: $input, prompt: Text(target(current)).foregroundColor(TrainingStyle.mark)
    ).multilineTextAlignment(.center)
      .font(.title2.bold()).keyboardType(.numberPad).focused($focused, equals: .repetitions)
      .frame(minHeight: 54).background(.quaternary, in: .rect(cornerRadius: 14))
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
          Image(systemName: "checkmark").font(.title2.bold()).frame(width: 54, height: 54)
            .foregroundStyle(TrainingStyle.paper).background(
              TrainingStyle.mark, in: .rect(cornerRadius: 12))
        }
      }.frame(width: 54, height: 54).contentShape(Rectangle())
    }.buttonStyle(.plain).disabled(!available || (reps ?? 0) < 1 || saving)
      .accessibilityLabel(
        "Log set \(current), \(reps ?? 0) repetitions, \(WorkoutLabels.weight(load.displayedGrams)) kilograms added"
      )
  }
}
