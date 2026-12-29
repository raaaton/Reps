import Foundation
import XCTest

@testable import RepsCore

final class FirstWorkoutTests: XCTestCase, @unchecked Sendable {
  func testFreshInstallAndFirstWorkoutSurviveReopening() async throws {
    let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
    defer { try? FileManager.default.removeItem(atPath: path) }
    let repo = try RepsRepository(path: path)
    let fresh = try await repo.snapshot()
    XCTAssertTrue(fresh.exercises.isEmpty)
    XCTAssertTrue(fresh.archivedExercises.isEmpty)
    XCTAssertTrue(fresh.schedules.isEmpty)
    XCTAssertTrue(fresh.weightItems.isEmpty)
    XCTAssertTrue(fresh.goals.isEmpty)
    XCTAssertTrue(fresh.skillProgress.isEmpty)
    XCTAssertTrue(fresh.variants.isEmpty)
    let overview = try await repo.workoutOverview(now: WorkoutClock.now)
    XCTAssertEqual(overview, .empty)
    let archive = try await repo.exportTraining(now: WorkoutClock.now)
    let decoded = try TrainingArchive.decode(archive.encoded())
    XCTAssertTrue(decoded.contents.bodyWeights.isEmpty)
    XCTAssertTrue(decoded.contents.skillSessions.isEmpty)
    XCTAssertTrue(decoded.contents.workouts.isEmpty)
    XCTAssertEqual(decoded.contents.configuration.backpackWeightGrams, 0)
    XCTAssertNil(fresh.barWeightGrams)
    XCTAssertTrue(fresh.offersFirstWorkout(in: overview))
    let copy = try RepsRepository(path: ":memory:")
    let preview = try await copy.previewArchiveImport(decoded, now: WorkoutClock.now)
    try await copy.applyTrainingImport(preview, now: WorkoutClock.now)
    let restored = try await copy.snapshot()
    XCTAssertEqual(restored, fresh)
    let exercise = TrainingExercise(
      id: "first", name: "Squat", tracking: .repetitions, setCount: 3, minimumReps: 5,
      maximumReps: 8, durationSeconds: nil, isEnabled: true)
    try await repo.saveExercise(exercise)
    let date = Date()
    var draft = try XCTUnwrap(fresh.newWorkout(on: date))
    XCTAssertEqual(draft.weekday, TrainingSnapshot.isoWeekday(on: date))
    XCTAssertTrue(draft.isEnabled)
    draft.name = "First"
    draft.addExercise(exercise.id)
    try await repo.saveSchedule(draft, creating: true)
    let reopened = try RepsRepository(path: path)
    let saved = try await reopened.snapshot()
    XCTAssertFalse(saved.offersFirstWorkout(in: overview))
    XCTAssertEqual(saved.schedules.map(\.id), [draft.id])
    XCTAssertEqual(saved.exercises.map(\.id), [exercise.id])
    let session = try await reopened.startWorkout(
      scheduleID: draft.id, now: WorkoutClock.now, calendar: .current)
    XCTAssertEqual(session.currentExercise?.definition.name, exercise.name)
  }

  func testUpgradePreservesPlansEquipmentAndHistoricalBackup() async throws {
    let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
    defer { try? FileManager.default.removeItem(atPath: path) }
    let old = try fixtureRepository(path: path)
    try await old.saveBackpackWeight(grams: 635)
    let before = try await old.snapshot()
    var archive = try await old.exportTraining(now: WorkoutClock.now)
    archive.version = 16
    let decoded = try TrainingArchive.decode(JSONEncoder().encode(archive))
    let db = try SQLiteDatabase(path: path)
    try db.execute("PRAGMA user_version=27")
    let updated = try RepsRepository(path: path)
    let after = try await updated.snapshot()
    XCTAssertEqual(before, after)
    XCTAssertFalse(after.offersFirstWorkout(in: .empty))
    let replacement = try RepsRepository(path: ":memory:")
    let preview = try await replacement.previewArchiveImport(decoded, now: WorkoutClock.now)
    try await replacement.applyTrainingImport(preview, now: WorkoutClock.now)
    let restored = try await replacement.snapshot()
    XCTAssertEqual(restored, before)
  }

  func testFirstBagMustBeConfiguredBeforeItems() async throws {
    let repo = try RepsRepository(path: ":memory:")
    let item = WeightItem(id: "plate", name: "Plate", grams: 500, isEnabled: true)
    do {
      try await repo.saveWeightItem(item)
      XCTFail("An item requires a backpack")
    } catch TrainingError.invalid {}
    try await repo.saveBackpackWeight(grams: 200)
    try await repo.saveWeightItem(item)
    let snapshot = try await repo.snapshot()
    XCTAssertEqual(
      try WeightInventory.loads(
        items: snapshot.weightItems, backpackGrams: snapshot.backpackWeightGrams
      ).map(\.grams), [0, 200, 700])
  }
}
