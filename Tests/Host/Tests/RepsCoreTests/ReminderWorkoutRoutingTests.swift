import Foundation
import XCTest

@testable import RepsCore

final class ReminderWorkoutRoutingTests: XCTestCase {
  private let dayKey = "2026-10-13"
  private var reminder: WorkoutReminder { WorkoutReminder(scheduleID: "legs.a", dayKey: dayKey) }

  func testWorkoutReminderUsesItsOccurrenceInsteadOfAnotherActiveWorkout() throws {
    let date = try XCTUnwrap(TrainingAnalytics.date(for: dayKey))
    let training = training(weekday: TrainingSnapshot.isoWeekday(on: date))
    XCTAssertEqual(
      reminder.target(in: training, workouts: .empty, now: date), .prepare(scheduleID: "legs.a"))

    let unrelated = overview(activeSchedule: "legs.b", activeDay: dayKey)
    XCTAssertEqual(
      reminder.target(in: training, workouts: unrelated, now: date), .schedule(id: "legs.a"))

    let matching = overview(activeSchedule: "legs.a", activeDay: dayKey)
    XCTAssertEqual(
      reminder.target(in: training, workouts: matching, now: date), .resume(workoutID: "active"))
  }

  func testOldReminderOpensHistoryOrScheduleWithoutPreparingAnotherDay() throws {
    let date = try XCTUnwrap(TrainingAnalytics.date(for: "2026-10-20"))
    let training = training(weekday: TrainingSnapshot.isoWeekday(on: date))
    let laterActive = overview(activeSchedule: "legs.a", activeDay: "2026-10-20")
    XCTAssertEqual(
      reminder.target(in: training, workouts: laterActive, now: date), .schedule(id: "legs.a"))

    let completed = WorkoutSummary(
      id: "completed", scheduleID: "legs.a", name: "Legs", dayKey: dayKey, startedAt: 1,
      endedAt: 2, status: .completed, setCount: 1)
    let overview = WorkoutOverview(active: nil, history: [completed], expiredRestIDs: [])
    XCTAssertEqual(
      reminder.target(in: training, workouts: overview, now: date),
      .history(workoutID: "completed"))
  }

  private func training(weekday: Int) -> TrainingSnapshot {
    let exercise = TrainingExercise(
      id: "squat", name: "Squat", tracking: .repetitions, setCount: 1, minimumReps: 1,
      maximumReps: 3, durationSeconds: nil, isEnabled: true)
    let schedule = TrainingSchedule(
      id: "legs.a", name: "Legs", weekday: weekday, isEnabled: true,
      reminderMinutes: 540, exerciseIDs: [exercise.id])
    return TrainingSnapshot(exercises: [exercise], schedules: [schedule], restSeconds: 60)
  }

  private func overview(activeSchedule: String, activeDay: String) -> WorkoutOverview {
    WorkoutOverview(
      active: WorkoutSession(
        id: "active", scheduleID: activeSchedule, name: "Legs", dayKey: activeDay,
        startedAt: 1, endedAt: nil, status: .active, restSeconds: 60, exercises: [], rest: nil),
      history: [], expiredRestIDs: [])
  }
}
