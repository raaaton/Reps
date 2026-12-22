import RepsCore
import SwiftUI
import UIKit

struct NotificationsSettingsView: View {
  @EnvironmentObject private var store: TrainingStore
  @ObservedObject private var reminders = LocalReminderCoordinator.shared
  @State private var saving = false
  @State private var error: String?
  @State private var testScheduled = false
  var testOpened = false

  var body: some View {
    TrainingContent { snapshot in
      Form {
        if reminders.authorization == .denied { systemSettings }
        Section {
          WorkoutReminderSwitch(saving: $saving)
          let schedules = snapshot.schedules.filter {
            $0.isEnabled && !snapshot.exercises(for: $0).isEmpty
          }.sorted { $0.weekday < $1.weekday }
          ForEach(schedules) { schedule in
            WorkoutReminderTime(
              name: schedule.name, weekday: schedule.weekday,
              minutes: schedule.reminderMinutes
            ) { minutes in
              try await store.setWorkoutReminder(scheduleID: schedule.id, minutes: minutes)
            }
          }
          if schedules.isEmpty {
            NavigationLink("Set Up Workouts") { PlanningView() }
          }
        } header: {
          Text("Workouts")
        } footer: {
          if !store.notificationPreferences.workoutsEnabled {
            Text("Turn on workout reminders to receive alerts at these times.")
          } else {
            Text("Starting a workout clears its reminder for the day.")
          }
        }
        Section {
          Toggle(
            "Monthly Reminder",
            isOn: Binding(
              get: { store.notificationPreferences.photosEnabled },
              set: { updatePhotos(enabled: $0) }))
          DatePicker(
            "Time",
            selection: Binding(
              get: { TrainingLabels.time(store.notificationPreferences.photoMinutes) },
              set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                updatePhotos(photoMinutes: (parts.hour ?? 0) * 60 + (parts.minute ?? 0))
              }), displayedComponents: .hourAndMinute)
        } header: {
          Text("Progress Photos")
        } footer: {
          Text(
            "On the first of each month, at the chosen time. The reminder opens the locked Private Vault."
          )
        }
        BodyWeightReminderSection(saving: $saving)
        if reminders.authorization != .denied { systemSettings }
        Section {
          Button("Send Test Notification", systemImage: "bell.badge") {
            saving = true
            testScheduled = false
            Task {
              defer { saving = false }
              do {
                try await reminders.sendTestNotification()
                testScheduled = true
              } catch { self.error = error.localizedDescription }
            }
          }
          if testScheduled {
            Text("Test scheduled. Tap it when it appears to return here.")
              .foregroundStyle(.secondary)
          } else if testOpened {
            Label("Test Notification Opened", systemImage: "checkmark.circle")
          }
        } footer: {
          Text("Sends one notification after 10 seconds, using your iOS notification settings.")
        }
        Section {
          LabeledContent("Scheduled Reminders", value: String(reminders.count))
          if let message = reminders.error { Text(message).foregroundStyle(.secondary) }
          Button("Sync Again", systemImage: "arrow.clockwise") {
            saving = true
            Task {
              await reminders.refresh()
              saving = false
            }
          }
        }
      }
      .disabled(saving)
    }
    .navigationTitle("Notifications")
    .task { await reminders.refresh() }
    .alert(
      "Notification Error",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("OK", role: .cancel) { error = nil }
    } message: {
      Text(error ?? "")
    }
  }
  private var systemSettings: some View {
    Section {
      Button("iOS Notification Settings", systemImage: "arrow.up.forward.app") {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
          UIApplication.shared.open(url)
        }
      }
    } footer: {
      Text(
        reminders.authorization == .denied
          ? "Allow notifications in iOS, then choose Lock Screen under Alerts. iOS controls how long they stay visible."
          : "Choose Lock Screen under Alerts in iOS. iOS controls how long notifications stay visible."
      )
    }
  }
  private func updatePhotos(enabled: Bool? = nil, photoMinutes: Int? = nil) {
    guard !saving else { return }
    saving = true
    Task {
      defer { saving = false }
      do {
        if enabled == true { try await reminders.requestPermissionIfNeeded() }
        var preferences = store.notificationPreferences
        if let enabled { preferences.photosEnabled = enabled }
        if let photoMinutes { preferences.photoMinutes = photoMinutes }
        try await store.saveNotificationPreferences(preferences)
      } catch { self.error = error.localizedDescription }
    }
  }
}

struct WorkoutReminderSwitch: View {
  @EnvironmentObject private var store: TrainingStore
  @ObservedObject private var reminders = LocalReminderCoordinator.shared
  @Binding var saving: Bool
  @State private var error: String?
  var inEditor = false

  var body: some View {
    Toggle(
      inEditor ? "Reminders for All Workouts" : "Workout Reminders",
      isOn: Binding(
        get: { store.notificationPreferences.workoutsEnabled }, set: update)
    )
    .alert(
      "Notification Error",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(error ?? "")
    }
    if inEditor && reminders.authorization == .denied {
      Button("Allow Notifications in iOS", systemImage: "arrow.up.forward.app") {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
          UIApplication.shared.open(url)
        }
      }
    }
  }

  private func update(_ enabled: Bool) {
    guard !saving else { return }
    saving = true
    Task {
      defer { saving = false }
      do {
        if enabled { try await reminders.requestPermissionIfNeeded() }
        var preferences = store.notificationPreferences
        preferences.workoutsEnabled = enabled
        try await store.saveNotificationPreferences(preferences)
      } catch { self.error = error.localizedDescription }
    }
  }
}
