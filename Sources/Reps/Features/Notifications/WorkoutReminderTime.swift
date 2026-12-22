import SwiftUI

struct WorkoutReminderTime: View {
  let name: String
  var weekday: Int?
  let minutes: Int?
  let save: (Int?) async throws -> Void
  @State private var editing = false
  @State private var time = Date()
  @State private var saving = false
  @State private var error: String?

  var body: some View {
    Button {
      time = minutes.map(TrainingLabels.time) ?? Date()
      editing = true
    } label: {
      LabeledContent {
        HStack(spacing: 6) {
          if let minutes {
            Text(TrainingLabels.time(minutes), style: .time)
          } else {
            Text("Off")
          }
          Image(systemName: "chevron.up.chevron.down").font(.caption)
        }
      } label: {
        VStack(alignment: .leading, spacing: 2) {
          Text(name)
          if let weekday {
            Text(TrainingLabels.weekday(weekday)).font(.caption).foregroundStyle(.secondary)
          }
        }
      }.frame(minHeight: 44).contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .sheet(isPresented: $editing) {
      NavigationStack {
        Form {
          DatePicker("Reminder Time", selection: $time, displayedComponents: .hourAndMinute)
            .datePickerStyle(.wheel).labelsHidden()
          if minutes != nil {
            Button("Remove Reminder", role: .destructive) { commit(nil) }.tint(.red)
          }
        }
        .navigationTitle(name).navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cancel", systemImage: "xmark") { editing = false }
          }
          ToolbarItem(placement: .confirmationAction) {
            RepsConfirmationButton(title: "Save") {
              let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
              commit((parts.hour ?? 0) * 60 + (parts.minute ?? 0))
            }
          }
        }
        .disabled(saving).interactiveDismissDisabled(saving)
        .alert(
          "Unable to Save",
          isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
        ) {
          Button("OK", role: .cancel) {}
        } message: {
          Text(error ?? "")
        }
      }.presentationDetents([.medium, .large])
    }
  }

  private func commit(_ value: Int?) {
    guard !saving else { return }
    saving = true
    Task {
      defer { saving = false }
      do {
        try await save(value)
        editing = false
      } catch { self.error = error.localizedDescription }
    }
  }
}
