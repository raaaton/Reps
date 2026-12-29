import Foundation
import XCTest

@testable import RepsCore

final class VariantWorkoutTests: XCTestCase, @unchecked Sendable {
  func testSessionChoiceLoadsOwnGoalsAndLocksEvenAfterCancelledCountdown() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let snapshot = try await repository.snapshot()
    let parent = try XCTUnwrap(snapshot.exercises.first { $0.id == "chin-ups" })
    var variant = ExerciseVariant.base(for: parent)
    variant.id = "chin-timed"
    variant.name = "Hold"
    variant.tracking = .duration
    variant.minimumReps = nil
    variant.maximumReps = nil
    variant.durationSeconds = 20
    try await repository.saveVariant(variant)
    let workout = try await repository.startWorkout(scheduleID: "pull-abs", now: 1_794_096_000_000)
    let occurrence = try XCTUnwrap(workout.currentExercise)
    try await repository.selectWorkoutVariant(
      workoutID: workout.id, exerciseID: occurrence.id, variantID: variant.id)
    let changed = try await repository.workout(id: workout.id)
    XCTAssertEqual(changed.currentExercise?.definition.variantID, variant.id)
    XCTAssertEqual(changed.currentExercise?.definition.setCount, occurrence.definition.setCount)
    let untouched = try await repository.snapshot()
    XCTAssertEqual(untouched.schedules, snapshot.schedules)
    try await repository.beginSet(
      workoutID: workout.id, exerciseID: occurrence.id, number: 1, now: workout.startedAt + 100)
    try await repository.cancelSetCountdown(
      workoutID: workout.id, exerciseID: occurrence.id, number: 1,
      expectedStart: workout.startedAt + 3100, now: workout.startedAt + 200)
    do {
      try await repository.selectWorkoutVariant(
        workoutID: workout.id, exerciseID: occurrence.id,
        variantID: ExerciseVariant.baseID(for: parent.id))
      XCTFail("A started first set must permanently lock the variant")
    } catch {}
    variant.name = "Renamed hold"
    variant.measure = "10"
    variant.unit = "cm"
    try await repository.saveVariant(variant)
    let frozen = try await repository.workout(id: workout.id)
    XCTAssertEqual(frozen.currentExercise?.definition.variant?.name, "Hold")
    XCTAssertNil(frozen.currentExercise?.definition.variant?.measure)
  }

  func testGoalsAndHistoryDoNotCrossVariants() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let snapshot = try await repository.snapshot()
    let parent = try XCTUnwrap(snapshot.exercises.first { $0.id == "push-ups" })
    var variant = ExerciseVariant.base(for: parent)
    variant.id = "hands-high"
    variant.name = "Hands elevated"
    variant.minimumReps = 3
    variant.maximumReps = 6
    try await repository.saveVariant(variant)
    let target = variant.applying(to: parent)
    let goal = ExerciseGoal(definition: target, load: .bodyweight, repetitions: [3, 4, 5, 6])
    try await repository.saveGoal(goal, original: nil, scheduleID: "push")
    let context = try await repository.goalContext(
      exerciseID: parent.id, scheduleID: "push", variantID: variant.id)
    XCTAssertEqual(context.adopted, goal)
    let base = try await repository.goalContext(
      exerciseID: parent.id, scheduleID: "push", variantID: parent.variantID)
    XCTAssertNil(base.adopted)
    let draft = ManualWorkout(
      id: "variant-history", name: "Manual", performedAt: 1_794_096_000_000,
      exercises: [
        ManualWorkoutExercise(
          catalogueID: parent.id, tracking: .repetitions,
          sets: [ManualWorkoutSet(repetitions: 6, weightGrams: 0)], feelingTenths: 50,
          variantID: variant.id)
      ])
    try await repository.addHistoricalWorkout(draft, now: draft.performedAt)
    let history = try await repository.exerciseHistory(exerciseID: parent.id, variantID: variant.id)
    XCTAssertEqual(history.count, 1)
    let baseHistory = try await repository.exerciseHistory(
      exerciseID: parent.id, variantID: parent.variantID)
    XCTAssertTrue(baseHistory.isEmpty)
    let baseSuggestion = try await repository.goalContext(
      exerciseID: parent.id, scheduleID: "push", variantID: parent.variantID)
    XCTAssertEqual(baseSuggestion.suggestion?.reason, .initial)
    var other = target
    other.variant = nil
    XCTAssertFalse(goal.isCompatible(with: other))
    XCTAssertEqual(
      Progression.assess(target: other, previous: history.first?.exercise, loads: [.bodyweight])
        .status, .insufficient)
  }
}

extension VariantWorkoutTests {
  func testChangingProgramSetsResizesOnlyThatContextAndKeepsOtherVariantGoals() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let snapshot = try await repository.snapshot()
    let parent = try XCTUnwrap(snapshot.exercises.first { $0.id == "push-ups" })
    var variant = ExerciseVariant.base(for: parent)
    variant.id = "hands"
    variant.name = "Hands"
    try await repository.saveVariant(variant)
    let goal = ExerciseGoal(
      definition: variant.applying(to: parent), load: .bodyweight, repetitions: [8, 9, 10, 11])
    try await repository.saveGoal(goal, original: nil, scheduleID: "push")
    var schedule = try XCTUnwrap(snapshot.schedules.first { $0.id == "push" })
    schedule.variantIDs[parent.id] = variant.id
    schedule.setCounts[parent.id] = 2
    try await repository.saveSchedule(schedule)
    let selected = try await repository.goalContext(
      exerciseID: parent.id, scheduleID: "push", variantID: variant.id)
    XCTAssertEqual(selected.adopted?.repetitions, [8, 9])
    schedule.variantIDs[parent.id] = parent.variantID
    try await repository.saveSchedule(schedule)
    let retained = try await repository.goalContext(
      exerciseID: parent.id, scheduleID: "push", variantID: variant.id)
    XCTAssertEqual(retained.adopted?.repetitions, [8, 9])
    let base = try await repository.goalContext(
      exerciseID: parent.id, scheduleID: "push", variantID: parent.variantID)
    XCTAssertNil(base.adopted)
  }

  func testCancelledCountdownLockSurvivesArchiveRestore() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let now = 1_794_096_000_000
    var snapshot = try await repository.snapshot()
    var schedule = try XCTUnwrap(snapshot.schedules.first { $0.id == "pull-abs" })
    schedule.exerciseIDs = ["l-sit"]
    try await repository.saveSchedule(schedule)
    let workout = try await repository.startWorkout(scheduleID: "pull-abs", now: now)
    let occurrence = try XCTUnwrap(workout.currentExercise)
    try await repository.beginSet(
      workoutID: workout.id, exerciseID: occurrence.id, number: 1, now: now)
    try await repository.cancelSetCountdown(
      workoutID: workout.id, exerciseID: occurrence.id, number: 1, expectedStart: now + 3000,
      now: now + 100)
    let archive = try await repository.exportTraining(now: now + 200)
    let decoded = try TrainingArchive.decode(archive.encoded())
    let target = try fixtureRepository(path: ":memory:")
    let preview = try await target.previewArchiveImport(decoded, now: now + 200)
    try await target.applyTrainingImport(preview, now: now + 200)
    snapshot = try await target.snapshot()
    var variant = try XCTUnwrap(snapshot.variants.first { $0.exerciseID == "l-sit" })
    variant.id = "advanced"
    variant.name = "Advanced"
    try await target.saveVariant(variant)
    do {
      try await target.selectWorkoutVariant(
        workoutID: workout.id, exerciseID: occurrence.id, variantID: variant.id)
      XCTFail("Restoring an unfinished workout must not unlock a started progression")
    } catch {}
  }
}

extension VariantWorkoutTests {
  func testRepeatedExerciseRowsKeepTheirProgressionsThroughRecordingAndRestore() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let now = 1_791_633_600_000
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
    let original = try await repository.snapshot()
    let exercise = try XCTUnwrap(original.exercises.first { $0.id == "push-ups" })
    var progression = ExerciseVariant.base(for: exercise)
    progression.id = "decline-push-ups"
    progression.name = "Decline"
    progression.minimumReps = 3
    progression.maximumReps = 6
    try await repository.saveVariant(progression)
    var schedule = try XCTUnwrap(original.schedules.first { $0.id == "push" })
    schedule.weekday = TrainingSnapshot.isoWeekday(on: WorkoutClock.date(now), calendar: calendar)
    schedule.removeAssignment("pike-push-ups")
    schedule.setCounts[exercise.id] = 1
    schedule.addExercise(exercise.id)
    let secondID = try XCTUnwrap(schedule.exerciseIDs.last)
    schedule.setCounts[secondID] = 2
    schedule.variantIDs[secondID] = progression.id
    try await repository.saveSchedule(schedule)
    let snapshot = try await repository.snapshot()
    let saved = try XCTUnwrap(snapshot.schedules.first { $0.id == schedule.id })
    let rows = snapshot.workoutAssignments(for: saved)
    XCTAssertEqual(rows.map(\.exercise.id), [exercise.id, exercise.id])
    XCTAssertEqual(rows.map(\.exercise.variantID), [exercise.variantID, progression.id])
    XCTAssertEqual(rows.map(\.exercise.setCount), [1, 2])
    let backpack = AvailableLoad(grams: 3000, components: [WeightInventory.bag])
    let choices = [secondID: backpack]
    XCTAssertEqual(rows[1].preparedLoad(in: snapshot, overrides: choices), backpack)
    XCTAssertEqual(
      rows[0].preparedLoad(in: snapshot, overrides: choices),
      rows[0].preparedLoad(in: snapshot, overrides: [:]))

    let variantGoal = ExerciseGoal(
      definition: rows[1].exercise, load: .bodyweight, repetitions: [4, 5])
    try await repository.saveGoal(
      variantGoal, original: nil, scheduleID: saved.id, assignmentID: secondID)

    let active = try await repository.startWorkout(
      scheduleID: saved.id, now: now, calendar: calendar,
      loadOverrides: [rows[0].assignmentID: .bodyweight])
    XCTAssertEqual(active.exercises.map(\.assignmentID), [nil, secondID])
    XCTAssertEqual(Set(active.exercises.map(\.id)).count, 2)
    XCTAssertEqual(active.exercises[1].goal, variantGoal)
    XCTAssertEqual(active.exercises[0].goal?.definition.variantID, exercise.variantID)

    let first = active.exercises[0]
    let second = active.exercises[1]
    try await repository.beginSet(workoutID: active.id, exerciseID: first.id, number: 1, now: now)
    try await repository.recordSet(
      workoutID: active.id, exerciseID: first.id, number: 1, repetitions: 9, weightGrams: 0,
      now: now + 100)
    try await repository.saveFeeling(
      workoutID: active.id, exerciseID: first.id, tenths: 50, now: now + 200)
    let afterFirst = try await repository.workout(id: active.id)
    let rest = try XCTUnwrap(afterFirst.rest)
    try await repository.changeRest(id: rest.id, action: .skip, now: now + 250)
    try await repository.beginSet(
      workoutID: active.id, exerciseID: second.id, number: 1, now: now + 300)
    try await repository.recordSet(
      workoutID: active.id, exerciseID: second.id, number: 1, repetitions: 4, weightGrams: 0,
      now: now + 400)
    let inProgress = try await repository.workout(id: active.id)

    let archive = try await repository.exportTraining(now: now + 500)
    let decoded = try TrainingArchive.decode(archive.encoded())
    let restored = try fixtureRepository(path: ":memory:")
    let preview = try await restored.previewArchiveImport(decoded, now: now + 500)
    try await restored.applyTrainingImport(preview, now: now + 500)
    let restoredWorkout = try await restored.workout(id: active.id)
    XCTAssertEqual(restoredWorkout, inProgress)
    let restoredSnapshot = try await restored.snapshot()
    XCTAssertEqual(
      restoredSnapshot.schedules.first { $0.id == saved.id }?.exerciseIDs, saved.exerciseIDs)

    try await restored.cancelWorkout(id: active.id, now: now + 600)
    let cancelled = try await restored.workout(id: active.id)
    let edit = ManualWorkout(
      id: cancelled.id, name: "Edited", performedAt: now,
      exercises: cancelled.exercises.reversed().map {
        ManualWorkoutExercise(
          catalogueID: $0.definition.id, tracking: $0.definition.tracking,
          sets: $0.sets.map {
            ManualWorkoutSet(
              repetitions: $0.repetitions, weightGrams: $0.weightGrams, sourceID: $0.id)
          }, feelingTenths: $0.feelingTenths, variantID: $0.definition.variantID,
          occurrenceID: $0.id)
      })
    try await restored.updateHistoricalWorkout(edit, original: cancelled, now: now + 700)
    let history = try await restored.workout(id: edit.id)
    XCTAssertEqual(history.exercises.map(\.id), cancelled.exercises.reversed().map(\.id))
    XCTAssertEqual(
      history.exercises.map(\.definition.variantID), [progression.id, exercise.variantID])

    XCTAssertEqual(history.exercises.map { $0.sets.first?.repetitions }, [4, 9])
    XCTAssertEqual(
      history.exercises.map { $0.sets.first?.id },
      [inProgress.exercises[1].sets[0].id, inProgress.exercises[0].sets[0].id])
    let csv = try TrainingCSV.encode([history])
    let fromCSV = try TrainingCSV.decode(csv)
    XCTAssertEqual(fromCSV.first?.exercises.map(\.id), history.exercises.map(\.id))

    var changed = saved
    changed.removeAssignment(secondID)
    try await repository.saveSchedule(changed)
    let afterRemoval = try await repository.snapshot()
    XCTAssertEqual(afterRemoval.schedules.first { $0.id == saved.id }?.exerciseIDs, [exercise.id])
    let frozenWorkout = try await repository.workout(id: active.id)
    XCTAssertEqual(frozenWorkout, inProgress)
  }
}
