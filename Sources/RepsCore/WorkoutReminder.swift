import Foundation

public struct WorkoutReminder: Equatable, Sendable {
  public enum Target: Hashable, Sendable {
    case prepare(scheduleID: String)
    case resume(workoutID: String)
    case history(workoutID: String)
    case schedule(id: String)
  }

  private static let prefix = "sport.local.workout."
  public let scheduleID: String
  public let dayKey: String

  init(scheduleID: String, dayKey: String) {
    self.scheduleID = scheduleID
    self.dayKey = dayKey
  }

  init?(identifier: String) {
    guard identifier.hasPrefix(Self.prefix) else { return nil }
    let occurrence = identifier.dropFirst(Self.prefix.count)
    guard let separator = occurrence.lastIndex(of: "."), separator != occurrence.startIndex
    else { return nil }
    let day = String(occurrence[occurrence.index(after: separator)...])
    guard day.utf8.count == 10, let date = TrainingAnalytics.date(for: day),
      WorkoutClock.dayKey(Int(date.timeIntervalSince1970 * 1000)) == day
    else { return nil }
    self.init(scheduleID: String(occurrence[..<separator]), dayKey: day)
  }

  var identifier: String { "\(Self.prefix)\(scheduleID).\(dayKey)" }

  public func target(
    in training: TrainingSnapshot, workouts: WorkoutOverview, now: Date,
    calendar: Calendar = .current
  ) -> Target {
    if let active = workouts.active, active.scheduleID == scheduleID, active.dayKey == dayKey {
      return .resume(workoutID: active.id)
    }
    if let completed = workouts.history.first(where: {
      $0.scheduleID == scheduleID && $0.dayKey == dayKey && $0.status == .completed
    }) {
      return .history(workoutID: completed.id)
    }
    let today = WorkoutClock.dayKey(Int(now.timeIntervalSince1970 * 1000), calendar: calendar)
    if workouts.active == nil, today == dayKey,
      training.schedule(on: now, calendar: calendar)?.id == scheduleID
    {
      return .prepare(scheduleID: scheduleID)
    }
    return .schedule(id: scheduleID)
  }
}
