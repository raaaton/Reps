import Foundation

extension TrainingSnapshot {
  public func offersFirstWorkout(in workouts: WorkoutOverview) -> Bool {
    schedules.isEmpty && workouts.active == nil && workouts.history.isEmpty
  }

  public func newWorkout(on date: Date = .now, calendar: Calendar = .current) -> TrainingSchedule? {
    let today = Self.isoWeekday(on: date, calendar: calendar)
    let available = (1...7).filter { day in !schedules.contains { $0.weekday == day } }
    guard let day = schedules.isEmpty ? today : available.first else { return nil }
    return TrainingSchedule(
      id: UUID().uuidString, name: "", weekday: day, isEnabled: true,
      reminderMinutes: nil, exerciseIDs: [])
  }
}
