import Foundation
import XCTest

@testable import RepsCore

final class ExerciseVariantTests: XCTestCase, @unchecked Sendable {
  func testBaseMigrationAndReopeningAreIdempotent() async throws {
    let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
    defer { try? FileManager.default.removeItem(atPath: path) }
    let repository = try fixtureRepository(path: path)
    let before = try await repository.snapshot()
    XCTAssertEqual(before.variants.count, before.exercises.count)
    XCTAssertEqual(Set(before.variants.map(\.id)).count, before.variants.count)
    let reopened = try fixtureRepository(path: path)
    let after = try await reopened.snapshot()
    XCTAssertEqual(before, after)
    for exercise in before.exercises {
      XCTAssertEqual(before.variants.filter { $0.exerciseID == exercise.id }.count, 1)
    }
  }

  func testMeasuresAcceptBothDecimalSeparatorsWithoutConvertingUnits() throws {
    XCTAssertEqual(try VariantMeasure.parse("15,50"), "15.5")
    XCTAssertEqual(try VariantMeasure.parse("0.125"), "0.125")
    XCTAssertEqual(try VariantMeasure.parse(""), nil)
    for invalid in ["NaN", "1,2.3", "1e3", "-3", "1 000", "inf"] {
      XCTAssertThrowsError(try VariantMeasure.parse(invalid))
    }
    var variant = ExerciseVariant.base(for: exercise())
    variant.id = "hands-15"
    variant.name = "Mains surélevées"
    variant.measure = "15.5"
    variant.unit = "cm libres"
    XCTAssertEqual(try variant.validated().unit, "cm libres")
    variant.unit = " "
    XCTAssertThrowsError(try variant.validated())
    variant.measure = nil
    variant.unit = nil
    XCTAssertNoThrow(try variant.validated())
  }

  func testNamedVariantsShareExerciseRangeAndKeepScheduleSetCount() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let initial = try await repository.snapshot()
    let parent = try XCTUnwrap(initial.exercises.first { $0.id == "push-ups" })
    var a = ExerciseVariant.base(for: parent)
    a.id = "hands-15"
    a.name = "Mains surélevées"
    a.measure = "15"
    a.unit = "cm"
    a.minimumReps = 3
    a.maximumReps = 6
    var b = a
    b.id = "hands-20"
    b.measure = "20"
    b.minimumReps = 7
    b.maximumReps = 9
    try await repository.saveVariant(a)
    try await repository.saveVariant(b)
    var schedule = try XCTUnwrap(initial.schedules.first { $0.id == "push" })
    schedule.setCounts[parent.id] = 5
    schedule.variantIDs[parent.id] = a.id
    try await repository.saveSchedule(schedule)
    let saved = try await repository.snapshot()
    let savedSchedule = try XCTUnwrap(saved.schedules.first { $0.id == "push" })
    let target = try XCTUnwrap(saved.exercises(for: savedSchedule).first { $0.id == parent.id })
    XCTAssertEqual(target.variantID, a.id)
    XCTAssertEqual(target.minimumReps, parent.minimumReps)
    XCTAssertEqual(target.setCount, 5)
    XCTAssertEqual(saved.variants.first { $0.id == b.id }?.minimumReps, parent.minimumReps)
    var updated = parent
    updated.minimumReps = 4
    updated.maximumReps = 5
    try await repository.saveExercise(updated)
    let changed = try await repository.snapshot()
    for variant in changed.variants where variant.exerciseID == parent.id {
      XCTAssertEqual(variant.minimumReps, 4)
      XCTAssertEqual(variant.maximumReps, 5)
    }
    try await repository.archiveVariant(id: a.id)
    let archived = try await repository.snapshot()
    XCTAssertTrue(try XCTUnwrap(archived.variants.first { $0.id == a.id }).isArchived)
    XCTAssertEqual(archived.schedules.first { $0.id == "push" }?.variantIDs[parent.id], a.id)
  }

  private func exercise() -> TrainingExercise {
    TrainingExercise(
      id: "test", name: "Test", tracking: .repetitions, setCount: 4,
      minimumReps: 8, maximumReps: 12, durationSeconds: nil, isEnabled: true)
  }
}

extension ExerciseVariantTests {
  func testParentRenamePreservesCustomBaseMetadata() async throws {
    let repository = try fixtureRepository(path: ":memory:")
    let snapshot = try await repository.snapshot()
    var parent = try XCTUnwrap(snapshot.exercises.first { $0.id == "push-ups" })
    var base = ExerciseVariant.base(for: parent)
    base.name = "Custom base"
    base.measure = "15"
    base.unit = "cm"
    try await repository.saveVariant(base)
    parent.name = "Renamed parent"
    try await repository.saveExercise(parent)
    let after = try await repository.snapshot()
    XCTAssertEqual(after.variants.first { $0.id == base.id }?.name, "Custom base")
    XCTAssertEqual(after.variants.first { $0.id == base.id }?.measure, "15")
    XCTAssertEqual(after.variants.first { $0.id == base.id }?.unit, "cm")
  }
}

extension ExerciseVariantTests {
  func testUpgradeUsesBaseRangeForExistingProgressions() async throws {
    let db = try SQLiteDatabase(path: ":memory:")
    try installWorkoutFixture(db)
    try TrainingSchema.migrate(db)
    try db.execute("ALTER TABLE exercises DROP COLUMN rest_override")
    try db.execute("ALTER TABLE workout_exercises DROP COLUMN rest_override")
    try db.execute("PRAGMA user_version=28")
    let row = try XCTUnwrap(db.query("SELECT * FROM exercises WHERE id='push-ups'").first)
    let parent = try TrainingExercise.read(row)
    var variant = ExerciseVariant.base(for: parent)
    variant.id = "legacy"
    variant.name = "Legacy"
    variant.minimumReps = 3
    variant.maximumReps = 5
    try db.execute(
      "INSERT INTO exercise_variants VALUES(?,?,?)",
      [.text(variant.id), .text(parent.id), try ExerciseVariantSchema.encode(variant)])
    let repo = try RepsRepository(path: ":memory:", database: db)
    let snapshot = try await repo.snapshot()
    let migrated = try XCTUnwrap(snapshot.definition(exerciseID: parent.id, variantID: variant.id))
    XCTAssertEqual(migrated.minimumReps, parent.minimumReps)
    XCTAssertEqual(migrated.maximumReps, parent.maximumReps)
    XCTAssertNil(migrated.restOverride)
    XCTAssertEqual(snapshot.restSeconds, 180)
  }
}
