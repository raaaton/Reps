import RepsCore
import SwiftUI

struct RepsTabView: View {
  @EnvironmentObject private var store: TrainingStore
  @EnvironmentObject private var vault: PhotoVaultStore
  @Environment(\.scenePhase) private var scenePhase
  @ObservedObject private var reminders = LocalReminderCoordinator.shared
  @State private var selection = 0
  @State private var navigationRevisions: [Int: UUID] = [:]
  @State private var workoutReminder: WorkoutReminder?
  @State private var photoReminder: UUID?
  @State private var testNotificationOpened = false
  @State private var settingsPath: [SettingsDestination] = []
  var body: some View {
    TabView(selection: $selection) {
      Tab("Today", systemImage: "figure.strengthtraining.traditional", value: 0) {
        NavigationStack {
          TodayView(workoutReminder: $workoutReminder)
        }
        .id(navigationRevisions[0])
        .labelStyle(RepsLabelStyle())
      }

      Tab("History", systemImage: "clock.arrow.circlepath", value: 1) {
        NavigationStack {
          HistoryView()
        }
        .id(navigationRevisions[1])
        .labelStyle(RepsLabelStyle())
      }

      Tab("Progress", systemImage: "chart.line.uptrend.xyaxis", value: 2) {
        NavigationStack { ProgressionView(photoReminder: $photoReminder) }
          .id(navigationRevisions[2])
          .labelStyle(RepsLabelStyle())
      }

      Tab("Settings", systemImage: "gearshape", value: 3) {
        NavigationStack(path: $settingsPath) {
          SettingsView(testNotificationOpened: testNotificationOpened)
        }
        .id(navigationRevisions[3])
        .labelStyle(RepsLabelStyle())
      }
    }
    .environment(\.locale, Locale(identifier: "en"))
    .onOpenURL { url in
      guard ["reps", "sport"].contains(url.scheme ?? ""), url.host == "workout" else { return }
      selection = 0
      store.requestWorkoutLink(url)
    }
    .onChange(of: settingsPath) { _, path in
      if path.isEmpty { testNotificationOpened = false }
    }
    .onChange(of: selection) { old, _ in
      if old == 2 {
        vault.leaveVault()
      } else {
        vault.lock()
      }
    }
    .onChange(of: scenePhase, initial: true) { _, _ in openReminder() }
    .onChange(of: reminders.navigationRequest, initial: true) { _, _ in openReminder() }
  }

  private func openReminder() {
    guard scenePhase == .active, let request = reminders.takeNavigationRequest() else { return }
    let destination = request.destination
    let target = destination.tabIndex
    // A notification replaces the source presentation and starts from the target's root.
    navigationRevisions[selection] = request.id
    navigationRevisions[target] = request.id
    if case .workout(let occurrence) = destination {
      workoutReminder = occurrence
    } else {
      workoutReminder = nil
    }
    vault.lock()
    photoReminder = destination == .photos ? request.id : nil
    if selection == 3 || target == 3 {
      testNotificationOpened = destination == .notifications
      settingsPath = testNotificationOpened ? [.notifications] : []
    }
    if destination == .bodyWeight {
      store.requestBodyWeightEntry()
    } else if store.bodyWeightEntryRequest != nil {
      store.consumeBodyWeightEntryRequest()
    }
    selection = target
  }
}
