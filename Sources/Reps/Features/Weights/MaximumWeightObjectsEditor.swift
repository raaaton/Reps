import RepsCore
import SwiftUI

struct MaximumWeightObjectsEditor: View {
  @Environment(\.dismiss) private var dismiss
  @State private var value: String
  @State private var saving = false
  @State private var error: String?
  @FocusState private var focused: Bool

  private let title: String
  private let allowsUnlimited: Bool
  private let onSave: (Int?) async throws -> Void
  @State private var limited: Bool

  init(
    maximum: Int?, title: String = "Maximum Objects", allowsUnlimited: Bool = false,
    onSave: @escaping (Int?) async throws -> Void
  ) {
    self.title = title
    self.allowsUnlimited = allowsUnlimited
    self.onSave = onSave
    _limited = State(initialValue: maximum != nil || !allowsUnlimited)
    _value = State(initialValue: String(maximum ?? 10))
  }

  private var maximum: Int? {
    guard let number = Int(value), (1...1000).contains(number) else { return nil }
    return number
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          if allowsUnlimited { Toggle("Limit Plates per End", isOn: $limited) }
          if limited {
            LabeledContent(title) {
              HStack {
                TextField("10", text: $value).keyboardType(.numberPad)
                  .multilineTextAlignment(.trailing).focused($focused)
                  .accessibilityLabel(title)
                Stepper(
                  title,
                  value: Binding(
                    get: { min(1000, max(1, Int(value) ?? 10)) }, set: { value = String($0) }
                  ), in: 1...1000
                ).labelsHidden()
              }
            }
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
            .tint(TrainingStyle.mark).labelStyle(.iconOnly).disabled(
              saving || (limited && maximum == nil))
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
    guard !saving, !limited || maximum != nil else { return }
    saving = true
    focused = false
    Task {
      defer { saving = false }
      do {
        try await onSave(limited ? maximum : nil)
        dismiss()
      } catch { self.error = error.localizedDescription }
    }
  }
}
