import Foundation
import RepsCore
import SportLiveSupport
import SwiftUI
import UIKit
import UserNotifications

struct NativeReminderTransport: ReminderTransport {
  func authorization() async -> ReminderAuthorization {
    switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
    case .notDetermined: .notDetermined
    case .denied: .denied
    case .authorized, .provisional, .ephemeral: .allowed
    @unknown default: .denied
    }
  }
  func pending() async -> [PendingReminder] {
    await UNUserNotificationCenter.current().pendingNotificationRequests().map { request in
      guard let trigger = request.trigger as? UNCalendarNotificationTrigger,
        let kindText = request.content.userInfo["kind"] as? String,
        let kind = ReminderKind(rawValue: kindText)
      else { return PendingReminder(id: request.identifier, occurrence: nil) }
      var components = trigger.dateComponents
      components.calendar = nil
      components.timeZone = nil
      return PendingReminder(
        id: request.identifier,
        occurrence: ReminderOccurrence(
          id: request.identifier, kind: kind, title: request.content.title,
          body: request.content.body, components: components, repeats: trigger.repeats,
          date: trigger.nextTriggerDate()))
    }
  }
  func remove(ids: [String]) async {
    if !ids.isEmpty {
      UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }
  }
  func add(_ request: ReminderOccurrence) async throws {
    let content = UNMutableNotificationContent()
    content.title = request.title
    content.body = request.body
    content.sound = .default
    content.userInfo = ["kind": request.kind.rawValue]
    var components = request.components
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .autoupdatingCurrent
    components.calendar = calendar
    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: request.repeats)
    try await UNUserNotificationCenter.current().add(
      UNNotificationRequest(identifier: request.id, content: content, trigger: trigger))
  }
}

struct ReminderNavigationRequest: Equatable {
  let id = UUID()
  let destination: ReminderDestination
}

@MainActor
final class LocalReminderCoordinator: ObservableObject {
  static let shared = LocalReminderCoordinator()
  @Published private(set) var authorization: ReminderAuthorization = .notDetermined
  @Published private(set) var count = 0
  @Published private(set) var error: String?
  @Published private(set) var navigationRequest: ReminderNavigationRequest?
  private var checkedLaunchAuthorization = false
  private let transport = NativeReminderTransport()
  private lazy var synchronizer = ReminderSynchronizer(transport: transport) {
    let repository = try await RepsRuntime.shared.repository()
    return try await repository.reminderContext()
  }
  func install() { UNUserNotificationCenter.current().delegate = RepsReminderDelegate.shared }
  func refresh() async {
    let result = await synchronizer.refresh()
    authorization = result.authorization
    count = result.count
    error = result.error
  }
  func requestPermissionOnLaunch() async {
    guard !checkedLaunchAuthorization else { return }
    checkedLaunchAuthorization = true
    do {
      if try await requestPermissionIfNeeded() {
        await refresh()
      }
    } catch {
      checkedLaunchAuthorization = false
    }
  }
  @discardableResult
  func requestPermissionIfNeeded() async throws -> Bool {
    authorization = await transport.authorization()
    guard authorization.mayRequest else { return false }
    _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [
      .alert, .sound,
    ])
    authorization = await transport.authorization()
    return true
  }
  func clearBodyWeightReminder(dayKey: String) async {
    let identifiers = [ReminderPlanner.bodyWeightIdentifier(dayKey: dayKey)]
    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: identifiers)
    center.removeDeliveredNotifications(withIdentifiers: identifiers)
  }
  func sendTestNotification() async throws {
    try await requestPermissionIfNeeded()
    guard authorization == .allowed else {
      throw TrainingError.invalid(
        "Allow notifications in iOS Notification Settings, then try again.")
    }
    let content = UNMutableNotificationContent()
    content.title = "Test Notification"
    content.body = "Your notification test has arrived."
    content.sound = .default
    try await UNUserNotificationCenter.current().add(
      UNNotificationRequest(
        identifier: ReminderPolicy.testIdentifier, content: content,
        trigger: UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)))
  }
  func route(_ destination: ReminderDestination) {
    navigationRequest = ReminderNavigationRequest(destination: destination)
  }
  func takeNavigationRequest() -> ReminderNavigationRequest? {
    let request = navigationRequest
    if request != nil { navigationRequest = nil }
    return request
  }
}

@MainActor
private final class RepsReminderDelegate: NSObject, UNUserNotificationCenterDelegate {
  static let shared = RepsReminderDelegate()
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    ReminderPolicy.presents(notification.request.identifier) ? [.banner, .list] : []
  }
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping @Sendable () -> Void
  ) {
    guard response.actionIdentifier == UNNotificationDefaultActionIdentifier else {
      completionHandler()
      return
    }
    let request = response.notification.request
    guard
      let destination = ReminderPolicy.destination(
        identifier: request.identifier, kind: request.content.userInfo["kind"] as? String)
    else {
      completionHandler()
      return
    }
    Task { @MainActor in
      LocalReminderCoordinator.shared.route(destination)
      completionHandler()
    }
  }
}

@MainActor
final class RepsAppDelegate: NSObject, UIApplicationDelegate {
  func application(
    _ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?
  ) -> UIInterfaceOrientationMask {
    .portrait
  }

  func application(
    _ application: UIApplication,
    willFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    LocalReminderCoordinator.shared.install()
    return true
  }
}
