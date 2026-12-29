import RepsCore
import SwiftUI

enum SettingsDestination: Hashable { case notifications }

struct SettingsView: View {
  @EnvironmentObject private var store: TrainingStore
  @ObservedObject private var reminders = LocalReminderCoordinator.shared
  @AppStorage(RepsHaptics.preferenceKey) private var hapticsEnabled = true
  var testNotificationOpened = false

  var body: some View {
    List {
      TrainingContent { snapshot in
        Section("Workout") {
          RestDurationButton(seconds: snapshot.restSeconds)
          StretchingSettingRow(enabled: snapshot.stretchingEnabled)
          Toggle("Haptic Feedback", systemImage: "hand.tap", isOn: $hapticsEnabled)
        }
        Section("Equipment & Goals") {
          NavigationLink {
            WeightInventoryView()
          } label: {
            SettingLabel(
              title: "Added Weight", symbol: "backpack",
              detail: snapshot.equipmentSummary)
          }
          NavigationLink {
            ExercisesView()
          } label: {
            SettingLabel(
              title: "Exercises", symbol: "figure.strengthtraining.traditional",
              detail: "Progressions, bar and body weight")
          }
        }
        Section("Schedule") {
          NavigationLink {
            PlanningView()
          } label: {
            let count = snapshot.schedules.filter {
              $0.isEnabled && !snapshot.exercises(for: $0).isEmpty
            }.count
            SettingLabel(
              title: "Weekly Program", symbol: "calendar",
              detail: count == 1 ? "1 workout per week" : "\(count) workouts per week")
          }
          NavigationLink(value: SettingsDestination.notifications) {
            SettingLabel(
              title: "Notifications", symbol: "bell", detail: notificationDetail(snapshot))
          }
        }
      }
      Section("Privacy & Data") {
        NavigationLink {
          VaultSettingsView()
        } label: {
          Label("Private Vault", systemImage: "lock")
        }
        NavigationLink {
          TrainingTransferView()
        } label: {
          Label("Import and Export", systemImage: "externaldrive")
        }
      }
      Section {
        NavigationLink {
          AboutView()
        } label: {
          Label("About", systemImage: "info.circle")
        }
      }
    }
    .navigationTitle("Settings")
    .scrollBounceBehavior(.basedOnSize)
    .navigationDestination(for: SettingsDestination.self) { destination in
      switch destination {
      case .notifications: NotificationsSettingsView(testOpened: testNotificationOpened)
      }
    }
  }

  private func notificationDetail(_ snapshot: TrainingSnapshot) -> String {
    let preferences = store.notificationPreferences
    if reminders.authorization == .denied { return "Disabled in iOS" }
    var parts: [String] = []
    if preferences.workoutsEnabled {
      let hasTime = snapshot.schedules.contains {
        $0.isEnabled && $0.reminderMinutes != nil && !snapshot.exercises(for: $0).isEmpty
      }
      parts.append(hasTime ? "Workouts" : "Choose workout times")
    }
    if preferences.weightEnabled { parts.append("Body weight") }
    if preferences.photosEnabled { parts.append("Photos") }
    return parts.isEmpty ? "Reminders off" : parts.joined(separator: " · ")
  }
}

extension TrainingSnapshot {
  var equipmentSummary: String {
    if backpackWeightGrams == 0 {
      return barWeightGrams.map { "Bar \(WorkoutLabels.weight($0)) kg" } ?? "Bodyweight only"
    }
    let bag = "Backpack \(WorkoutLabels.weight(backpackWeightGrams)) kg"
    if let barWeightGrams { return bag + " · Bar \(WorkoutLabels.weight(barWeightGrams)) kg" }
    return bag + " · Add a bar"
  }
}

struct StretchingSettingRow: View {
  @EnvironmentObject private var store: TrainingStore
  let enabled: Bool
  @State private var saving = false
  @State private var error: String?

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Toggle(
        "Stretching", systemImage: "figure.flexibility",
        isOn: Binding(
          get: { enabled },
          set: { value in
            guard !saving else { return }
            saving = true
            Task {
              defer { saving = false }
              do { try await store.saveStretching(enabled: value) } catch {
                self.error = error.localizedDescription
              }
            }
          })
      )
      .disabled(saving)
    }
    .alert(
      "Unable to Save",
      isPresented: Binding(
        get: { error != nil }, set: { if !$0 { error = nil } }
      )
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(error ?? "")
    }
  }
}
