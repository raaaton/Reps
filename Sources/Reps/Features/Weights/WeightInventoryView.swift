import RepsCore
import SwiftUI

struct WeightInventoryView: View {
  @EnvironmentObject private var store: TrainingStore
  var managingFromPicker = false
  @State private var editing: WeightItem?
  @State private var deleting: WeightItem?
  @State private var busy = false
  @State private var editingMaximum = false
  @State private var editingBackpack = false
  @State private var editingBar = false
  @State private var editingHandle = false
  @State private var editingPlateLimit = false
  @State private var error: String?
  var body: some View {
    TrainingContent { snapshot in
      List {
        let unavailable = snapshot.schedules.filter(\.isEnabled).flatMap {
          snapshot.workoutAssignments(for: $0)
        }.filter { target in
          !store.isLoadAvailable(
            target.preparedLoad(in: snapshot, overrides: [:]), for: target.exercise)
        }
        if !managingFromPicker && !unavailable.isEmpty {
          Section("Review Loads") {
            ForEach(unavailable) { target in
              VStack(alignment: .leading, spacing: 6) {
                Text(target.schedule.name).trainingHeader()
                ExerciseGoalRow(
                  exercise: target.exercise, scheduleID: target.schedule.id,
                  assignmentID: target.assignmentID, showsName: true)
              }
            }
          }
        }
        Section {
          NavigationLink {
            LoadCombinations()
          } label: {
            VStack(alignment: .leading, spacing: 6) {
              Text("Available Loads").trainingHeader()
              let choices = WeightInventory.spacedLoads(store.availableLoads).filter {
                $0.grams > 0
              }
              if let first = choices.first, let last = choices.last {
                Text(
                  first == last
                    ? first.weightTitle : "\(WorkoutLabels.weight(first.grams))–\(last.weightTitle)"
                )
                .font(.title.bold()).monospacedDigit()
                Text(choices.count == 1 ? "1 backpack load" : "\(choices.count) backpack loads")
                  .font(.subheadline).foregroundStyle(.secondary)
              } else {
                Text("Bodyweight only").font(.headline)
              }
            }.padding(.vertical, 6)
          }
        }
        Section {
          equipmentButton(
            "Empty Backpack", symbol: "backpack",
            value: snapshot.backpackWeightGrams == 0
              ? "Set Weight" : "\(WorkoutLabels.weight(snapshot.backpackWeightGrams)) kg"
          ) { editingBackpack = true }
          equipmentButton(
            "Maximum Objects", symbol: "shippingbox",
            value: String(snapshot.maximumWeightObjects)
          ) { editingMaximum = true }
        } header: {
          Text("Backpack")
        } footer: {
          Text(
            snapshot.backpackWeightGrams == 0
              ? "Set the empty backpack weight before adding items."
              : "Each load includes the empty backpack. The limit counts individual objects inside it."
          )
        }
        Section {
          equipmentButton(
            "Bar Weight", symbol: "dumbbell",
            value: snapshot.barWeightGrams.map { "\(WorkoutLabels.weight($0)) kg" } ?? "Set Weight"
          ) { editingBar = true }
          if !managingFromPicker, snapshot.barWeightGrams != nil {
            if snapshot.exercises.isEmpty {
              NavigationLink("Set Up Exercises") { ExercisesView() }
            } else {
              DisclosureGroup {
                ForEach(snapshot.exercises.filter { $0.dumbbellMode == nil }) { exercise in
                  Toggle(
                    exercise.name,
                    isOn: Binding(
                      get: { exercise.barEnabled == true },
                      set: { enabled in setBar(enabled, for: exercise) }))
                }
              } label: {
                let enabled = snapshot.exercises.filter { $0.barEnabled == true }
                SettingLabel(
                  title: "Use Bar by Exercise", symbol: "list.bullet",
                  detail: enabled.isEmpty
                    ? "No exercises selected"
                    : enabled.map(\.name).joined(separator: ", "))
              }
            }
          }
        } header: {
          Text("Bar")
        } footer: {
          Text(
            snapshot.barWeightGrams == nil
              ? "Set the bar weight first, then choose which exercises use it."
              : "Selected exercises include the bar once, with or without the backpack. Changes apply to future workouts."
          )
        }
        Section("Dumbbells") {
          equipmentButton(
            "Handle Weight", symbol: "dumbbell",
            value: snapshot.handleWeightGrams.map { "\(WorkoutLabels.weight($0)) kg" }
              ?? "Set Weight"
          ) { editingHandle = true }
          equipmentButton(
            "Maximum Plates per End", symbol: "shippingbox",
            value: snapshot.maximumPlatesPerEnd.map(String.init) ?? "Unlimited"
          ) { editingPlateLimit = true }
        }
        ForEach([false, true], id: \.self) { plate in
          Section {
            Button(plate ? "Add Plate" : "Add Book", systemImage: "plus.circle.fill") {
              editing = WeightItem(
                id: UUID().uuidString, name: "", grams: 0, isEnabled: true,
                isPlate: plate ? true : nil)
            }
            ForEach(snapshot.weightItems.filter { ($0.isPlate == true) == plate }) { item in
              Button {
                editing = item
              } label: {
                HStack {
                  VStack(alignment: .leading, spacing: 4) {
                    Text(item.name).font(.headline)
                    Text(
                      "\(item.quantity) × \(WorkoutLabels.weight(item.grams)) kg\(item.isEnabled ? "" : " · Disabled")"
                    )
                    .font(.subheadline).foregroundStyle(.secondary)
                  }
                  Spacer()
                  Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                }.contentShape(Rectangle())
              }.buttonStyle(.plain)
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                  Button("Delete", systemImage: "trash", role: .destructive) { deleting = item }
                    .tint(
                      .red
                    )
                    .labelStyle(.titleAndIcon)
                }
                .contextMenu {
                  Button("Edit", systemImage: "pencil") { editing = item }
                  RepsDestructiveButton("Delete", systemImage: "trash") { deleting = item }
                }
            }
          } header: {
            Text(plate ? "Plates" : "Books")
          }
        }
      }
      .disabled(busy)
      .sheet(item: $editing) { WeightItemEditor(item: $0) }
      .sheet(isPresented: $editingBackpack) {
        EquipmentWeightEditor(
          title: "Backpack",
          grams: snapshot.backpackWeightGrams == 0 ? nil : snapshot.backpackWeightGrams
        ) {
          try await store.saveBackpackWeight(grams: $0)
        }
      }
      .sheet(isPresented: $editingBar) {
        EquipmentWeightEditor(title: "Bar", grams: snapshot.barWeightGrams) {
          try await store.saveBarWeight(grams: $0)
        }
      }
      .sheet(isPresented: $editingMaximum) {
        MaximumWeightObjectsEditor(maximum: snapshot.maximumWeightObjects) {
          if let maximum = $0 { try await store.saveMaximumWeightObjects(maximum) }
        }
      }
      .sheet(isPresented: $editingHandle) {
        EquipmentWeightEditor(title: "Dumbbell Handle", grams: snapshot.handleWeightGrams) {
          try await store.saveHandleWeight(grams: $0)
        }
      }
      .sheet(isPresented: $editingPlateLimit) {
        MaximumWeightObjectsEditor(
          maximum: snapshot.maximumPlatesPerEnd, title: "Maximum Plates per End",
          allowsUnlimited: true
        ) { try await store.saveMaximumPlatesPerEnd($0) }
      }
      .repsConfirmation(
        "Delete This Item?",
        isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
        presenting: deleting
      ) { item in
        Button("Delete", role: .destructive) { remove(item) }
        Button("Cancel", role: .cancel) { deleting = nil }
      } message: { item in
        Text(
          "“\(item.name)” will no longer be available. Recorded loads and compositions will be kept."
        )
      }
      .alert(
        "Unable to Update",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK", role: .cancel) { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
    .navigationTitle("Added Weight").navigationBarTitleDisplayMode(.inline)
  }
  private func equipmentButton(
    _ title: String, symbol: String, value: String,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      LabeledContent {
        HStack(spacing: 6) {
          Text(value).monospacedDigit()
          Image(systemName: "chevron.up.chevron.down").font(.caption)
        }
      } label: {
        Label(title, systemImage: symbol)
      }
      .frame(minHeight: 44).contentShape(Rectangle())
    }.buttonStyle(.plain)
  }

  private func setBar(_ enabled: Bool, for exercise: TrainingExercise) {
    guard !busy else { return }
    busy = true
    var updated = exercise
    updated.barEnabled = enabled ? true : nil
    Task {
      defer { busy = false }
      do { try await store.saveExercise(updated) } catch { self.error = error.localizedDescription }
    }
  }

  private func remove(_ item: WeightItem) {
    deleting = nil
    busy = true
    Task {
      defer { busy = false }
      do { try await store.deleteWeightItem(id: item.id) } catch {
        self.error = error.localizedDescription
      }
    }
  }
}

private struct WeightItemEditor: View {
  @EnvironmentObject private var store: TrainingStore
  @Environment(\.dismiss) private var dismiss
  @State private var item: WeightItem
  @State private var weight: String
  @State private var quantity: String
  @State private var saving = false
  @State private var error: String?
  @FocusState private var focused: Bool
  init(item: WeightItem) {
    _item = State(initialValue: item)
    _quantity = State(initialValue: String(item.quantity))
    _weight = State(initialValue: item.grams > 0 ? WorkoutLabels.weight(item.grams) : "")
  }
  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("Item Name", text: $item.name).focused($focused)
          LabeledContent("Unit Weight (kg)") {
            TextField("0,9", text: $weight).keyboardType(.decimalPad).multilineTextAlignment(
              .trailing
            ).focused($focused)
              .accessibilityLabel("Weight of one item in kilograms")
          }
          LabeledContent("Quantity") {
            HStack {
              TextField("1", text: $quantity).keyboardType(.numberPad)
                .multilineTextAlignment(.trailing).focused($focused)
                .accessibilityLabel("Available quantity")
              Stepper(
                "Quantity",
                value: Binding(
                  get: { min(1000, max(1, Int(quantity) ?? item.quantity)) },
                  set: { quantity = String($0) }
                ), in: 1...1000
              ).labelsHidden()
            }
          }
          Picker(
            "Type",
            selection: Binding(
              get: { item.isPlate == true }, set: { item.isPlate = $0 ? true : nil })
          ) {
            Text("Book").tag(false)
            Text("Plate").tag(true)
          }
          Toggle("Include in Combinations", isOn: $item.isEnabled)
        }
      }.disabled(saving)
        .navigationTitle(item.grams == 0 ? "New Item" : "Edit Item")
        .navigationBarTitleDisplayMode(.inline).interactiveDismissDisabled(saving)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cancel", systemImage: "xmark") { dismiss() }.tint(TrainingStyle.mark)
              .labelStyle(
                .iconOnly
              ).disabled(
                saving)
          }
          ToolbarItem(placement: .confirmationAction) {
            Button(saving ? "Saving…" : "Save", systemImage: "checkmark") { save() }
              .tint(TrainingStyle.mark).labelStyle(.iconOnly)
              .disabled(
                saving || item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                  || weight.isEmpty || !(1...1000).contains(Int(quantity) ?? 0))
          }
          ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button("Dismiss keyboard", systemImage: "keyboard.chevron.compact.down") {
              focused = false
            }.tint(TrainingStyle.mark).labelStyle(.iconOnly)
          }
        }
        .alert(
          "Item Not Saved",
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
        guard let count = Int(quantity), (1...1000).contains(count) else {
          throw TrainingError.invalid("Enter a quantity from 1 to 1,000.")
        }
        item.quantity = count
        item.grams = try WorkoutWeight.grams(weight)
        try await store.saveWeightItem(item)
        dismiss()
      } catch { self.error = error.localizedDescription }
    }
  }
}

private struct LoadCombinations: View {
  private enum Equipment: Hashable {
    case backpack, backpackAndBar, dumbbells
  }

  @EnvironmentObject private var store: TrainingStore
  @State private var equipment: Equipment = .backpack
  @State private var singleDumbbell = false
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    TrainingContent { snapshot in
      List {
        if textSize.isAccessibilitySize {
          equipmentPicker.pickerStyle(.menu)
        } else {
          equipmentPicker.pickerStyle(.segmented).listRowBackground(Color.clear)
        }

        if equipment == .dumbbells, snapshot.handleWeightGrams != nil {
          Toggle("Single Dumbbell", isOn: $singleDumbbell)
        }

        let choices = loads(in: snapshot)
        if choices.isEmpty {
          ContentUnavailableView(
            equipment == .dumbbells ? "Set Handle Weight" : "Set Bar Weight",
            systemImage: "dumbbell",
            description: Text("Enter the weight in Added Weight to see available loads."))
        } else {
          Section {
            ForEach(choices) { load in loadRow(load) }
          } footer: {
            if equipment == .dumbbells {
              if !singleDumbbell { Text("Weight is shown per dumbbell.") }
            } else {
              Text(
                "For similar weights, Reps prioritizes fewer objects and spaces choices at least 0.5 kg apart."
              )
            }
          }
        }
      }
    }
    .navigationTitle("Available Loads").navigationBarTitleDisplayMode(.inline)
  }

  private var equipmentPicker: some View {
    Picker("Equipment", selection: $equipment) {
      Text("Backpack").tag(Equipment.backpack)
      Text("Backpack + Bar").tag(Equipment.backpackAndBar)
      Text("Dumbbells").tag(Equipment.dumbbells)
    }
  }

  private func loads(in snapshot: TrainingSnapshot) -> [AvailableLoad] {
    switch equipment {
    case .backpack:
      return WeightInventory.spacedLoads(store.availableLoads)
    case .backpackAndBar:
      guard let grams = snapshot.barWeightGrams else { return [] }
      return WeightInventory.spacedLoads(
        WeightInventory.barLoads(from: store.availableLoads, barGrams: grams))
    case .dumbbells:
      return DumbbellLoads.calculate(
        items: snapshot.weightItems, handleGrams: snapshot.handleWeightGrams ?? 0,
        mode: singleDumbbell ? .single : .pair, maximumPlates: snapshot.maximumPlatesPerEnd)
    }
  }

  @ViewBuilder
  private func loadRow(_ load: AvailableLoad) -> some View {
    if load.grams == 0 {
      Text("Bodyweight · 0 kg")
    } else {
      DisclosureGroup {
        if let mode = load.dumbbellMode {
          if let handle = load.components.first(where: { $0.id == DumbbellLoads.handleID }) {
            LabeledContent("Handle Weight", value: "\(WorkoutLabels.weight(handle.unitGrams)) kg")
          }
          Text(load.packingList).font(.subheadline)
          if mode == .pair {
            LabeledContent("Total", value: "\(WorkoutLabels.weight(load.grams)) kg")
          }
        } else {
          ForEach(load.components) { component in
            LabeledContent(
              component.id == WeightInventory.bag.id ? "Backpack" : component.displayName,
              value: "\(WorkoutLabels.weight(component.grams)) kg")
          }
        }
      } label: {
        VStack(alignment: .leading, spacing: 4) {
          Text(load.weightTitle).font(.headline)
          if load.dumbbellMode == nil {
            Text(
              load.components.map {
                $0.id == WeightInventory.bag.id ? "Backpack" : $0.displayName
              }
              .joined(separator: " + ")
            ).font(.subheadline).foregroundStyle(.secondary)
          }
        }.padding(.vertical, 4)
      }
    }
  }
}
