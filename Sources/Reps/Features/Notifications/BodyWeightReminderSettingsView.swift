import RepsCore
import SwiftUI

struct BodyWeightReminderSection: View {
  @EnvironmentObject private var store: TrainingStore
  @State private var expanded = false
  @State private var weekday = 1
  @State private var time = Date()
  @Binding var saving: Bool
  @State private var error: String?

  private var preferences: NotificationPreferences { store.notificationPreferences }

  private var summary: String {
    guard preferences.weightEnabled, let day = preferences.weightWeekday,
      let minutes = preferences.weightMinutes
    else { return "Off" }
    return
      "\(TrainingLabels.weekday(day)) · \(TrainingLabels.time(minutes).formatted(date: .omitted, time: .shortened))"
  }

  var body: some View {
    Section {
      DisclosureGroup(isExpanded: $expanded) {
        Picker("Day", selection: $weekday) {
          ForEach(1...7, id: \.self) { day in
            Text(TrainingLabels.weekday(day)).tag(day)
          }
        }
        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
        Button(preferences.weightEnabled ? "Save Changes" : "Enable Reminder") {
          save(enabled: true)
        }.buttonStyle(.borderless)
        if preferences.weightEnabled {
          Button("Turn Off Reminder") { save(enabled: false) }.buttonStyle(.borderless)
        }
      } label: {
        SettingLabel(title: "Weekly Weigh-In", symbol: "bell", detail: summary)
      }
      .disabled(saving)
      .onChange(of: expanded) { _, open in
        if open {
          weekday = preferences.weightWeekday ?? TrainingSnapshot.isoWeekday(on: .now)
          time = TrainingLabels.time(preferences.weightMinutes ?? 9 * 60)
        }
      }
      .alert(
        "Notification Error",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK", role: .cancel) {}
      } message: {
        Text(error ?? "")
      }
    } footer: {
      if expanded {
        Text(
          "Recording your weight clears that day’s reminder. Alerts show no measurements. Open Reps every 28 days to refresh reminders."
        )
      }
    }
  }

  private func save(enabled: Bool) {
    guard !saving else { return }
    saving = true
    Task {
      defer { saving = false }
      do {
        if enabled {
          let reminders = LocalReminderCoordinator.shared
          try await reminders.requestPermissionIfNeeded()
          guard reminders.authorization == .allowed else {
            throw TrainingError.invalid(
              "Allow notifications in iOS Notification Settings, then save your reminder again.")
          }
        }
        var updated = store.notificationPreferences
        updated.weightEnabled = enabled
        if enabled {
          let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
          updated.weightWeekday = weekday
          updated.weightMinutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }
        try await store.saveNotificationPreferences(updated)
        expanded = false
      } catch { self.error = error.localizedDescription }
    }
  }
}
