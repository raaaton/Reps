import RepsCore
import SwiftUI

struct EquipmentWeightEditor: View {
  @Environment(\.dismiss) private var dismiss
  @State private var value: String
  @State private var saving = false
  @State private var error: String?
  @FocusState private var focused: Bool

  let title: String
  let saveWeight: (Int) async throws -> Void

  init(title: String, grams: Int?, saveWeight: @escaping (Int) async throws -> Void) {
    self.title = title
    self.saveWeight = saveWeight
    _value = State(initialValue: grams.map(WorkoutLabels.weight) ?? "")
  }

  private var grams: Int? {
    guard let grams = try? WorkoutWeight.grams(value), grams > 0 else { return nil }
    return grams
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          LabeledContent("Weight (kg)") {
            TextField("Required", text: $value).keyboardType(.decimalPad)
              .multilineTextAlignment(.trailing).focused($focused)
              .accessibilityLabel("\(title) weight in kilograms")
          }
        }
      }
      .disabled(saving)
      .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
      .interactiveDismissDisabled(saving)
      .scrollDismissesKeyboard(.interactively)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel", systemImage: "xmark") { dismiss() }.tint(TrainingStyle.mark).labelStyle(
            .iconOnly
          )
          .disabled(saving)
        }
        ToolbarItem(placement: .confirmationAction) {
          Button(saving ? "Saving…" : "Save", systemImage: "checkmark") { save() }
            .tint(TrainingStyle.mark).labelStyle(.iconOnly).disabled(saving || grams == nil)
        }
        ToolbarItemGroup(placement: .keyboard) {
          Spacer()
          Button("Dismiss keyboard", systemImage: "keyboard.chevron.compact.down") {
            focused = false
          }.tint(TrainingStyle.mark).labelStyle(.iconOnly)
        }
      }
      .alert(
        "Unable to Update",
        isPresented: Binding(
          get: { error != nil }, set: { if !$0 { error = nil } }
        )
      ) {
        Button("OK", role: .cancel) { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
  }

  private func save() {
    guard !saving, let grams else { return }
    saving = true
    focused = false
    Task {
      defer { saving = false }
      do {
        try await saveWeight(grams)
        dismiss()
      } catch { self.error = error.localizedDescription }
    }
  }
}
