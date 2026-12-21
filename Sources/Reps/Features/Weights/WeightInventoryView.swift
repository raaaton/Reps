import RepsCore
import SwiftUI

struct WeightInventoryView: View {
  @EnvironmentObject private var store: TrainingStore
  @State private var editing: WeightItem?
  @State private var deleting: WeightItem?
  @State private var busy = false
  @State private var editingMaximum = false
  @State private var editingBackpack = false
  @State private var editingBar = false
  @State private var error: String?
  var body: some View {
    TrainingContent { snapshot in
      List {
        Section {
          Button {
            editingBackpack = true
          } label: {
            LabeledContent(
              "Backpack", value: "\(WorkoutLabels.weight(snapshot.backpackWeightGrams)) kg")
          }.buttonStyle(.plain)
          Button {
            editingBar = true
          } label: {
            LabeledContent(
              "Bar",
              value: snapshot.barWeightGrams.map { "\(WorkoutLabels.weight($0)) kg" }
                ?? "Set Weight")
          }.buttonStyle(.plain)
          Button {
            editingMaximum = true
          } label: {
            LabeledContent("Maximum Objects", value: String(snapshot.maximumWeightObjects))
          }.buttonStyle(.plain)
        }
        .listRowBackground(TrainingStyle.surface)
        Section("Items") {
          if snapshot.weightItems.isEmpty {
            Text("Add an item with +.").foregroundStyle(.secondary)
          }
          ForEach(snapshot.weightItems) { item in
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
                Button("Delete", systemImage: "trash", role: .destructive) { deleting = item }.tint(
                  .red
                )
                .labelStyle(.titleAndIcon)
              }
              .contextMenu {
                Button("Edit", systemImage: "pencil") { editing = item }
                RepsDestructiveButton("Delete", systemImage: "trash") { deleting = item }
              }
          }
        }
        Section {
          ForEach(WeightInventory.spacedLoads(store.availableLoads)) { load in
            if load.grams == 0 {
              Text("Bodyweight · 0 kg")
            } else {
              DisclosureGroup("\(WorkoutLabels.weight(load.grams)) kg") {
                ForEach(load.components) { component in
                  LabeledContent(
                    component.displayName, value: "\(WorkoutLabels.weight(component.grams)) kg")
                }
              }
            }
          }
        } header: {
          Text("Available Loads")
        }
      }
      .disabled(busy)
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button("Add Item", systemImage: "plus") {
            editing = WeightItem(id: UUID().uuidString, name: "", grams: 0, isEnabled: true)
          }.tint(TrainingStyle.mark)
        }
      }
      .sheet(item: $editing) { WeightItemEditor(item: $0) }
      .sheet(isPresented: $editingBackpack) {
        EquipmentWeightEditor(title: "Backpack", grams: snapshot.backpackWeightGrams) {
          try await store.saveBackpackWeight(grams: $0)
        }
      }
      .sheet(isPresented: $editingBar) {
        EquipmentWeightEditor(title: "Bar", grams: snapshot.barWeightGrams) {
          try await store.saveBarWeight(grams: $0)
        }
      }
      .sheet(isPresented: $editingMaximum) {
        MaximumWeightObjectsEditor(maximum: snapshot.maximumWeightObjects)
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
    .trainingList()
    .navigationTitle("Added Weight")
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
