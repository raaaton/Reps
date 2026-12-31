import RepsCore
import SwiftUI

struct WeightSelectionRow: View {
  @EnvironmentObject private var store: TrainingStore
  @Binding var selection: AvailableLoad
  let exercise: TrainingExercise
  var title = "Added Weight"
  @State private var choosing = false
  var body: some View {
    Button {
      choosing = true
    } label: {
      VStack(alignment: .leading, spacing: 5) {
        LabeledContent(title) {
          HStack(spacing: 6) {
            Text(selection.weightTitle).font(.headline).monospacedDigit()
            Image(systemName: "chevron.up.chevron.down").font(.caption)
          }.foregroundStyle(.primary)
        }
        if !store.isLoadAvailable(selection, for: exercise) {
          Label("Combination unavailable · Choose again", systemImage: "exclamationmark.triangle")
            .font(.subheadline)
        } else if selection.grams > 0 {
          Text(selection.packingList).font(.subheadline).foregroundStyle(.secondary)
        }
      }
      .frame(minHeight: 44).contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .combine)
    .sheet(isPresented: $choosing) {
      LoadPicker(
        exercise: exercise,
        selected: selection
      ) { selection = $0 }
    }
  }
}

extension AvailableLoad {
  var weightTitle: String {
    grams == 0 ? "Bodyweight" : "\(WorkoutLabels.weight(displayedGrams)) kg"
  }

  var packingList: String {
    if let mode = dumbbellMode {
      let ends = DumbbellLoads.plateCountsByEnd(for: self)
      guard let first = ends.first, ends.contains(where: { !$0.isEmpty }) else {
        return mode == .pair ? "Handles only" : "Handle only"
      }
      func describe(_ plates: [Int: Int]) -> String {
        plates.sorted { $0.key > $1.key }.map { grams, count in
          let weight = "\(WorkoutLabels.weight(grams)) kg"
          return count == 1 ? weight : "\(count) × \(weight)"
        }.joined(separator: " + ")
      }
      if ends.allSatisfy({ $0 == first }) {
        return "\(describe(first)) per end"
      }
      return ends.enumerated().map { index, plates in
        let side = index.isMultiple(of: 2) ? "Left" : "Right"
        let label = mode == .pair ? "Dumbbell \(index / 2 + 1), \(side)" : side
        return "\(label): \(plates.isEmpty ? "No plates" : describe(plates))"
      }.joined(separator: "\n")
    }
    return components.map { component in
      let name = component.id == WeightInventory.bag.id ? "Backpack" : component.displayName
      return "\(name) (\(WorkoutLabels.weight(component.grams)) kg)"
    }.joined(separator: " + ")
  }
}

struct LoadPicker: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var store: TrainingStore
  let exercise: TrainingExercise
  let selected: AvailableLoad
  var onClose: (() -> Void)? = nil
  let onSelect: (AvailableLoad) -> Void

  var body: some View {
    NavigationStack {
      LoadOptions(
        loads: store.loadChoices(retaining: selected, for: exercise),
        selected: selected, available: store.isLoadAvailable(selected, for: exercise),
        exercise: exercise
      ) { load in
        onSelect(load)
        close()
      }
      .navigationTitle("Added Weight").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel", systemImage: "xmark", action: close).labelStyle(.iconOnly)
        }
        ToolbarItem(placement: .primaryAction) {
          NavigationLink {
            WeightInventoryView(managingFromPicker: true)
          } label: {
            Label("Edit Equipment", systemImage: "backpack")
          }
        }
      }
    }
  }

  private func close() {
    if let onClose { onClose() } else { dismiss() }
  }
}

private struct LoadOptions: View {
  let loads: [AvailableLoad]
  let selected: AvailableLoad
  let available: Bool
  let exercise: TrainingExercise
  let choose: (AvailableLoad) -> Void
  @State private var query = ""

  var body: some View {
    let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
    let numericSearch = search.replacingOccurrences(of: ",", with: ".")
    let matches =
      search.isEmpty
      ? loads
      : loads.filter {
        $0.weightTitle.replacingOccurrences(of: ",", with: ".")
          .localizedCaseInsensitiveContains(numericSearch)
          || $0.components.contains {
            ($0.id == WeightInventory.bag.id ? "Backpack" : $0.displayName)
              .localizedCaseInsensitiveContains(search)
          }
      }
    ScrollViewReader { reader in
      List {
        if !available {
          Label(
            "The saved load is unavailable. Choose a replacement.",
            systemImage: "exclamationmark.triangle")
        } else if !loads.contains(selected) {
          Section("Current combination") { option(selected) }
        }
        Section(exercise.displayName) {
          ForEach(matches) { load in
            option(load).id(load.grams)
          }
          if matches.isEmpty {
            ContentUnavailableView.search(text: query)
          }
        }
      }
      .trainingList()
      .searchable(text: $query, prompt: "Weight in kg or item")
      .onAppear {
        if available && query.isEmpty && loads.contains(selected) {
          reader.scrollTo(selected.grams, anchor: .center)
        }
      }
    }
  }

  private func option(_ load: AvailableLoad) -> some View {
    Button {
      choose(load)
    } label: {
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          Text(load.weightTitle).font(.title3.bold()).monospacedDigit()
          if load.grams > 0 {
            Text(load.packingList).font(.subheadline).foregroundStyle(.secondary)
          }
        }
        Spacer()
        if load == selected {
          Image(systemName: "checkmark.circle.fill").font(.title2)
        }
      }.frame(minHeight: 48).contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(load == selected ? .isSelected : [])
  }
}
