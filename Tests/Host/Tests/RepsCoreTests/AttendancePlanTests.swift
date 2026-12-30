import Foundation
import XCTest

@testable import RepsCore

extension WorkoutTests {
  func testInlineLoggingIsAtomic() async throws {
    let repo = try fixtureRepository(path: ":memory:")
    let session = try await start(repo)
    let exercise = try XCTUnwrap(session.currentExercise)
    func log(_ number: Int, _ variant: String) async throws {
      try await repo.recordSet(
        workoutID: session.id, exerciseID: exercise.id, number: number, repetitions: 8,
        weightGrams: 0, load: .bodyweight, directVariantID: variant, now: now + 1000)
    }
    do {
      try await log(1, "wrong")
      XCTFail()
    } catch {}
    try await log(1, exercise.definition.variantID)
    try await log(1, exercise.definition.variantID)
    do {
      try await log(2, exercise.definition.variantID)
      XCTFail()
    } catch {}
    let saved = try await repo.workout(id: session.id)
    XCTAssertEqual(saved.phase, .resting)
    XCTAssertEqual(saved.currentExercise?.sets.count, 1)
    XCTAssertEqual(saved.currentExercise?.canChangeVariant, false)
  }

  func testFridayStartsAfterAdditionAndStopsAfterRemoval() throws {
    let history = [
      WorkoutSummary(
        id: "one", scheduleID: "tue", name: "Upper", dayKey: "2026-12-01", startedAt: now,
        endedAt: now, status: .completed, setCount: 2)
    ]
    let days = TrainingAnalytics.attendance(
      history: history,
      ending: try XCTUnwrap(TrainingAnalytics.date(for: "2026-12-26", calendar: calendar)),
      calendar: calendar, attendancePlan: ["2026-12-01": 2, "2026-12-12": 18, "2026-12-20": 2])
    func state(_ day: String) -> AttendanceState? { days.first { $0.key == day }?.state }
    XCTAssertEqual(state("2026-12-11"), .neutral)
    XCTAssertEqual(state("2026-12-18"), .missed)
    XCTAssertEqual(state("2026-12-25"), .neutral)
    XCTAssertEqual(state("2026-12-08"), .missed)
  }

  func testOldPlanMigrationAndBackup() async throws {
    let file = path()
    let db = try SQLiteDatabase(path: file)
    try installWorkoutFixture(db)
    try db.execute("INSERT INTO schedules VALUES('fri','Friday',5,1,NULL)")
    try db.execute(
      "INSERT INTO workouts VALUES('a','pull-abs','Sunday','2025-01-05',1,2,'completed',90)")
    try db.execute("DROP TABLE attendance_plan")
    try db.execute("PRAGMA user_version=25")
    try TrainingSchema.migrate(db)
    XCTAssertEqual(
      try db.query("SELECT mask FROM attendance_plan WHERE day='2025-01-05'").first?.integer(
        "mask"), 64)
    try db.execute("DELETE FROM workouts")
    try db.execute("DELETE FROM schedules WHERE id='fri'")
    let repo = try fixtureRepository(path: file)
    let snapshot = try await repo.snapshot()
    let archive = try await repo.exportTraining(now: WorkoutClock.now)
    let decoded = try TrainingArchive.decode(archive.encoded())
    XCTAssertEqual(decoded.contents.configuration.attendancePlan, snapshot.attendancePlan)
  }
}

extension WorkoutTests {
  func testCustomWarmUpCountIsFrozen() async throws {
    let repo = try fixtureRepository(path: ":memory:")
    do {
      _ = try await repo.startWorkout(
        scheduleID: "pull-abs", now: now, calendar: calendar, includeSupport: true, warmUpSets: 3)
      XCTFail("Accepted invalid count")
    } catch {}
    let workout = try await repo.startWorkout(
      scheduleID: "pull-abs", now: now, calendar: calendar, includeSupport: true, warmUpSets: 1)
    XCTAssertEqual(workout.support?.steps.filter { $0.kind == .warmUp }.count, 1)
    let archive = try await repo.exportTraining(now: now)
    XCTAssertEqual(
      try TrainingArchive.decode(archive.encoded()).contents.workouts.first?.support,
      workout.support)
  }

  func testScheduleChangesAndRestore() async throws {
    let repo = try fixtureRepository(path: ":memory:")
    let key = WorkoutClock.dayKey(WorkoutClock.now)
    let schedule = TrainingSchedule(
      id: "friday", name: "Friday", weekday: 5, isEnabled: true, reminderMinutes: nil,
      exerciseIDs: ["chin-ups"])
    try await repo.saveSchedule(schedule, creating: true)
    let archive = try await repo.exportTraining(now: WorkoutClock.now)
    let plan = try XCTUnwrap(archive.contents.configuration.attendancePlan)
    XCTAssertEqual((plan[key] ?? 0) & 16, 16)
    try await repo.deleteSchedule(id: schedule.id)
    let removed = try await repo.snapshot()
    XCTAssertEqual((removed.attendancePlan?[key] ?? 0) & 16, 0)
    let preview = try await repo.previewArchiveImport(
      TrainingArchive.decode(archive.encoded()), now: WorkoutClock.now)
    try await repo.applyTrainingImport(preview, now: WorkoutClock.now)
    let restored = try await repo.snapshot()
    XCTAssertEqual(restored.attendancePlan, plan)
    var legacy = archive
    legacy.version = 14
    legacy.contents.configuration.attendancePlan = nil
    let decoded = try TrainingArchive.decode(JSONEncoder().encode(legacy))
    XCTAssertEqual(decoded.version, 18)
    XCTAssertNil(decoded.contents.configuration.attendancePlan)
  }
}
