import Foundation
import XCTest

@testable import RepsCore

final class BodyWeightLoadTests: XCTestCase, @unchecked Sendable {
  private let now = 1_791_892_800_000
  private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
  }

  func testHistoricalSetsUseNearestWeighInAndCurrentPercentageAcrossTransfer() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let snapshot = try await repository.snapshot()
    var exercise = try XCTUnwrap(snapshot.exercises.first { $0.tracking == .repetitions })
    let measurement = BodyWeightMeasurement(id: "latest", dayKey: "2026-10-11", grams: 80_001)
    try await repository.saveBodyWeight(
      BodyWeightMeasurement(id: "older", dayKey: "2026-10-10", grams: 70_000),
      original: nil, now: now, calendar: utc)
    try await repository.saveBodyWeight(measurement, original: nil, now: now, calendar: utc)
    try await repository.saveBodyWeight(
      BodyWeightMeasurement(id: "later", dayKey: "2026-10-13", grams: 90_000),
      original: nil, now: now, calendar: utc)
    let performedAt = now - 86_400_000
    try await repository.addHistoricalWorkout(
      ManualWorkout(
        id: "record", name: "Workout", performedAt: performedAt,
        exercises: [
          ManualWorkoutExercise(
            catalogueID: exercise.id, tracking: .repetitions,
            sets: [ManualWorkoutSet(repetitions: 10, weightGrams: 10_000)], feelingTenths: 80)
        ]), now: now, calendar: utc)
    let original = try await repository.workout(id: "record")
    XCTAssertNil(original.exercises.first?.sets.first?.bodyWeightLoadGrams)
    exercise.bodyWeightPercentage = 75
    try await repository.saveExercise(exercise)
    let workout = try await repository.workout(id: "record")
    let occurrence = try XCTUnwrap(workout.exercises.first)
    let set = try XCTUnwrap(occurrence.sets.first)
    XCTAssertNil(occurrence.definition.bodyWeightPercentage)
    XCTAssertEqual(set.weightGrams, 10_000)
    XCTAssertEqual(set.bodyWeightLoadGrams, 60_001)
    XCTAssertEqual(set.totalWeightGrams, 70_001)
    let csv = try TrainingCSV.decode(TrainingCSV.encode([workout]))
    XCTAssertEqual(csv.first?.exercises.first?.sets, [set])
    XCTAssertEqual(csv.first?.exercises.first?.definition, occurrence.definition)
    let archive = try await repository.exportTraining(now: now)
    let decoded = try TrainingArchive.decode(archive.encoded())
    let destination = try fixtureRepository(path: ":memory:")
    let preview = try await destination.previewArchiveImport(decoded, now: now)
    try await destination.applyTrainingImport(preview, now: now)
    let restored = try await destination.workout(id: workout.id)
    XCTAssertEqual(restored.exercises.first?.sets, [set])

    let revised = BodyWeightMeasurement(id: "latest", dayKey: "2026-10-11", grams: 82_000)
    try await destination.saveBodyWeight(revised, original: measurement, now: now, calendar: utc)
    let updated = try await destination.workout(id: workout.id)
    XCTAssertEqual(updated.exercises.first?.sets.first?.bodyWeightLoadGrams, 61_500)
    try await destination.deleteBodyWeight(revised)
    let changed = try await destination.workout(id: workout.id)
    XCTAssertEqual(changed.exercises.first?.sets.first?.bodyWeightLoadGrams, 67_500)
    try await destination.updateHistoricalWorkout(
      ManualWorkout(
        id: workout.id, name: "Edited", performedAt: now - 3 * 86_400_000,
        exercises: [
          ManualWorkoutExercise(
            catalogueID: exercise.id, tracking: .repetitions,
            sets: [ManualWorkoutSet(repetitions: 9, weightGrams: 12_000, sourceID: set.id)],
            feelingTenths: 80)
        ]), original: changed, now: now, calendar: utc)
    let records = try await destination.exerciseHistory(exerciseID: exercise.id)
    XCTAssertEqual(records.first?.exercise.sets.first?.bodyWeightLoadGrams, 52_500)
    let load = SessionTrends.points(
      records: records, metric: .load, tracking: .repetitions, weight: nil,
      since: .distantPast, calendar: utc)
    let volume = SessionTrends.points(
      records: records, metric: .volume, tracking: .repetitions, weight: nil,
      since: .distantPast, calendar: utc)
    XCTAssertEqual(load.first?.total, 64_500)
    XCTAssertEqual(volume.first?.total, 580_500)
    exercise.bodyWeightPercentage = nil
    try await destination.saveExercise(exercise)
    let disabled = try await destination.workout(id: workout.id)
    XCTAssertEqual(disabled.exercises.first?.sets.first?.totalWeightGrams, 12_000)
    exercise.bodyWeightPercentage = 50
    try await destination.saveExercise(exercise)
    try await destination.archiveExercise(id: exercise.id)
    let archived = try await destination.workout(id: workout.id)
    XCTAssertEqual(archived.exercises.first?.sets.first?.totalWeightGrams, 47_000)
  }

  func testTimedSetRetryAndCorrectionUseAvailableWeighIns() async throws {
    let start = 1_791_720_000_000
    let repository = try fixtureRepository(path: ":memory:")
    let snapshot = try await repository.snapshot()
    var exercise = try XCTUnwrap(snapshot.exercises.first { $0.id == "l-sit" })
    exercise.bodyWeightPercentage = 75
    try await repository.saveExercise(exercise)
    var schedule = try XCTUnwrap(snapshot.schedules.first { $0.id == "pull-abs" })
    schedule.exerciseIDs = [exercise.id]
    try await repository.saveSchedule(schedule)
    let workout = try await repository.startWorkout(
      scheduleID: schedule.id, now: start, calendar: utc)
    let exerciseID = try XCTUnwrap(workout.currentExercise?.id)
    let measurement = BodyWeightMeasurement(id: "weight", dayKey: "2026-10-10", grams: 80_000)
    try await repository.saveBodyWeight(measurement, original: nil, now: start, calendar: utc)
    try await repository.beginSet(
      workoutID: workout.id, exerciseID: exerciseID, number: 1, weightGrams: 10_000, now: start)
    try await repository.finishTimedSet(
      workoutID: workout.id, exerciseID: exerciseID, number: 1, now: start + 10_000)
    try await repository.finishTimedSet(
      workoutID: workout.id, exerciseID: exerciseID, number: 1, now: start + 11_000)
    let saved = try await repository.workout(id: workout.id)
    let set = try XCTUnwrap(saved.currentExercise?.sets.first)
    XCTAssertEqual(set.bodyWeightLoadGrams, 60_000)
    try await repository.correctSet(
      workoutID: workout.id, exerciseID: exerciseID, original: set, repetitions: nil,
      durationMS: 8000, weightGrams: 12_000)
    let corrected = try await repository.workout(id: workout.id)
    XCTAssertEqual(corrected.currentExercise?.sets.first?.totalWeightGrams, 72_000)
    try await repository.deleteBodyWeight(measurement)
    let cleared = try await repository.workout(id: workout.id)
    XCTAssertEqual(cleared.currentExercise?.sets.first?.totalWeightGrams, 12_000)
  }

  func testExercisePercentageRejectsValuesOutsideRange() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let snapshot = try await repository.snapshot()
    var exercise = try XCTUnwrap(snapshot.exercises.first)
    for invalid in [-1, 101] {
      exercise.bodyWeightPercentage = invalid
      do {
        try await repository.saveExercise(exercise)
        XCTFail("Accepted percentage outside range")
      } catch let error as TrainingError {
        guard case .invalid = error else { throw error }
      }
    }
  }
}
