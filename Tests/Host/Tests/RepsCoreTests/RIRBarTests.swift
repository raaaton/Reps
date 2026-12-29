import Foundation
import XCTest

@testable import RepsCore

final class RIRBarTests: XCTestCase, @unchecked Sendable {
  func testReminderCanRouteFromPreviouslyDeliveredIdentifierWithoutPayload() {
    XCTAssertEqual(
      ReminderPolicy.destination(identifier: "sport.local.photos.monthly", kind: nil), .photos)
    XCTAssertEqual(
      ReminderPolicy.destination(identifier: "sport.local.bodyweight.2026-12-05", kind: nil),
      .bodyWeight)
    XCTAssertEqual(
      ReminderPolicy.destination(identifier: "sport.local.workout.legs.a.2026-12-05", kind: nil),
      .workout(WorkoutReminder(scheduleID: "legs.a", dayKey: "2026-12-05")))
    XCTAssertNil(ReminderPolicy.destination(identifier: "sport.local.other", kind: "photos"))
  }

  func testBarAddsItsOwnWeightAndDoesNotCountTowardBagObjectLimit() throws {
    let items = [WeightItem(id: "book", name: "Book", grams: 500, isEnabled: true)]
    let bagLoads = try WeightInventory.loads(items: items, maximumObjects: 1)
    let loads = WeightInventory.barLoads(from: bagLoads, barGrams: 2500)
    XCTAssertEqual(loads.map(\.grams), [2500, 5500, 6000])
    let load = try XCTUnwrap(loads.last)
    XCTAssertEqual(load.components.map(\.id), [WeightInventory.barID, "base-bag", "book"])
    for choice in loads {
      XCTAssertTrue(
        WeightInventory.isAvailable(choice, items: items, maximumObjects: 1, barGrams: 2500))
      XCTAssertFalse(
        WeightInventory.isAvailable(choice, items: items, maximumObjects: 1, barGrams: 3000))
    }
    XCTAssertTrue(WeightInventory.isAvailable(.bodyweight, items: items, barGrams: 2500))
  }

  func testBarIsEnabledForOneExerciseAndRecordedLoadStaysFrozen() async throws {
    let repo = try fixtureRepository(path: ":memory:")
    let date = try XCTUnwrap(TrainingAnalytics.date(for: "2026-12-05"))
    let now = Int(date.timeIntervalSince1970 * 1000)
    let snapshot = try await repo.snapshot()
    var schedule = try XCTUnwrap(snapshot.schedules.first { $0.id == "push" })
    var weighted = try XCTUnwrap(snapshot.exercises.first { $0.id == "push-ups" })
    weighted.barEnabled = true
    do {
      try await repo.saveExercise(weighted)
      XCTFail("Enabled a bar without its weight")
    } catch {}
    try await repo.saveExercise(weighted, newBarWeight: 1250)
    schedule.exerciseIDs = ["push-ups", "pike-push-ups"]
    schedule.setCounts = ["push-ups": 1, "pike-push-ups": 1]
    try await repo.saveSchedule(schedule)
    let started = try await repo.startWorkout(scheduleID: schedule.id, now: now)
    let first = try XCTUnwrap(started.exercises.first)
    let second = try XCTUnwrap(started.exercises.last)
    XCTAssertEqual(first.definition.barEnabled, true)
    XCTAssertNil(second.definition.barEnabled)
    let bar = try XCTUnwrap(first.goal?.load)
    XCTAssertEqual(bar.grams, 1250)
    XCTAssertTrue(bar.usesBar)
    try await repo.beginSet(workoutID: started.id, exerciseID: first.id, number: 1, now: now + 1)
    try await repo.recordSet(
      workoutID: started.id, exerciseID: first.id, number: 1, repetitions: 12,
      weightGrams: bar.grams, load: bar, now: now + 2)
    try await repo.saveFeeling(
      workoutID: started.id, exerciseID: first.id, tenths: WorkoutRIR.threeToFive.code, now: now + 3
    )
    try await repo.saveBarWeight(grams: 1750)
    let resumed = try await repo.workout(id: started.id)
    XCTAssertEqual(resumed.exercises.first?.sets.first?.weightGrams, 1250)
    XCTAssertEqual(resumed.exercises.first?.sets.first?.components, bar.components)
    XCTAssertEqual(resumed.exercises.first?.feelingTenths, WorkoutRIR.threeToFive.code)
    XCTAssertNil(resumed.exercises.last?.definition.barEnabled)
  }

  func testLoadProgressionRespectsReserveInsteadOfIncreasingAtFailure() throws {
    let exercise = TrainingExercise(
      id: "curls", name: "Curls", tracking: .repetitions, setCount: 1, minimumReps: 8,
      maximumReps: 12, durationSeconds: nil, isEnabled: true, barEnabled: true)
    let loads = WeightInventory.barLoads(from: try WeightInventory.loads(items: []), barGrams: 1000)
    let set = WorkoutSet(
      id: "set", number: 1, repetitions: 12, durationMS: nil, weightGrams: 1000, completedAt: 1,
      components: loads.first?.components)
    let workout = WorkoutExercise(
      id: "exercise", definition: exercise, sets: [set], feelingTenths: nil,
      setStartedAt: nil, setWeightGrams: nil, setEndedAt: nil)
    XCTAssertEqual(
      Progression.assess(
        target: exercise, previous: workout, loads: loads, feelingTenths: WorkoutRIR.failure.code
      ).status, .noLighterLoad)
    XCTAssertEqual(
      Progression.assess(
        target: exercise, previous: workout, loads: loads, feelingTenths: WorkoutRIR.zeroToTwo.code
      ).status, .achieved)
    for reserve in [WorkoutRIR.threeToFive, .sixOrMore] {
      XCTAssertEqual(
        Progression.assess(
          target: exercise, previous: workout, loads: loads, feelingTenths: reserve.code
        ).nextLoad, loads.last)
    }
  }

  func testBarWeightAndRIRSurviveBackupAndCSVRoundTrip() async throws {
    let repo = try fixtureRepository(path: ":memory:")
    try await repo.saveBarWeight(grams: 1250)
    let now = 1_791_720_000_000
    let snapshot = try await repo.snapshot()
    XCTAssertEqual(snapshot.barWeightGrams, 1250)
    var exercise = try XCTUnwrap(snapshot.exercises.first { $0.tracking == .repetitions })
    exercise.barEnabled = true
    try await repo.saveExercise(exercise)
    try await repo.addHistoricalWorkout(
      ManualWorkout(
        id: "rir-record", name: "RIR", performedAt: now,
        exercises: [
          ManualWorkoutExercise(
            catalogueID: exercise.id, tracking: .repetitions,
            sets: [ManualWorkoutSet(repetitions: 8, weightGrams: 1250)],
            feelingTenths: WorkoutRIR.threeToFive.code)
        ]),
      now: now)
    let workout = try await repo.workout(id: "rir-record")
    XCTAssertEqual(workout.exercises.first?.feelingTenths, WorkoutRIR.threeToFive.code)
    let csv = try TrainingCSV.decode(TrainingCSV.encode([workout]))
    XCTAssertEqual(csv.first?.exercises.first?.feelingTenths, WorkoutRIR.threeToFive.code)
    XCTAssertEqual(csv.first?.exercises.first?.definition.barEnabled, true)
    let archive = try await repo.exportTraining(now: now)
    let decoded = try TrainingArchive.decode(archive.encoded())
    let restored = try fixtureRepository(path: ":memory:")
    let preview = try await restored.previewArchiveImport(decoded, now: now)
    try await restored.applyTrainingImport(preview, now: now)
    let restoredSnapshot = try await restored.snapshot()
    XCTAssertEqual(restoredSnapshot.barWeightGrams, 1250)
    XCTAssertEqual(
      restoredSnapshot.exercises.first { $0.id == exercise.id }?.barEnabled, true)
    let restoredWorkout = try await restored.workout(id: workout.id)
    XCTAssertEqual(restoredWorkout.exercises.first, workout.exercises.first)
  }
}
