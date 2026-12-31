import Foundation
import XCTest

@testable import RepsCore

final class MuscleMassTests: XCTestCase, @unchecked Sendable {
  func testOptionalPercentage() throws {
    XCTAssertNil(try BodyWeightInput.muscleMilliPercent(from: " "))
    XCTAssertEqual(try BodyWeightInput.muscleMilliPercent(from: "40,5"), 40_500)
    XCTAssertEqual(try BodyWeightInput.muscleMilliPercent(from: "100.0"), 100_000)
    for input in ["0", "-1", "100.001", "4.5.6", "NaN", "1.2222"] {
      XCTAssertThrowsError(try BodyWeightInput.muscleMilliPercent(from: input))
    }
  }

  func testMuscleTrendUsesEachWeightAndSkipsMissingValues() {
    let weights = [
      BodyWeightMeasurement(
        id: "a", dayKey: "2026-10-01", grams: 70_000, muscleMilliPercent: 40_500),
      BodyWeightMeasurement(id: "b", dayKey: "2026-10-02", grams: 71_000),
      BodyWeightMeasurement(
        id: "c", dayKey: "2026-10-03", grams: 72_001, muscleMilliPercent: 50_000),
    ]
    let points = BodyWeightTrend.points(
      measurements: weights, period: .threeMonths,
      ending: TrainingAnalytics.date(for: "2026-10-04")!, metric: .muscle)
    XCTAssertEqual(points.map(\.kilograms), [28.35, 36.001])
    XCTAssertEqual(BodyWeightTrend.deltaGrams(points: points), 7651)
  }

  func testMigrationAndBackup() async throws {
    let now = 1_791_892_800_000
    let db = try SQLiteDatabase(path: ":memory:")
    try db.execute(
      "CREATE TABLE body_weight_measurements(id TEXT PRIMARY KEY,day_key TEXT UNIQUE,grams INTEGER)"
    )
    try db.execute("INSERT INTO body_weight_measurements VALUES('a','2026-10-01',70000)")
    try db.execute(
      "CREATE TABLE preferences(id INTEGER PRIMARY KEY, backpack_weight_grams INTEGER NOT NULL CHECK(backpack_weight_grams>0))"
    )
    try db.execute("INSERT INTO preferences VALUES(1,1250)")
    try db.execute("CREATE TABLE exercises(id TEXT PRIMARY KEY)")
    try db.execute("CREATE TABLE workout_exercises(id TEXT PRIMARY KEY)")
    try db.execute("CREATE TABLE exercise_variants(payload TEXT, exercise_id TEXT)")
    try db.execute("CREATE TABLE weight_items(id TEXT PRIMARY KEY)")
    try db.execute("PRAGMA user_version=26")
    try TrainingSchema.migrate(db)
    XCTAssertEqual(
      try db.query("SELECT * FROM preferences").first?.integer("backpack_weight_grams"), 1250)
    let row = try XCTUnwrap(db.query("SELECT * FROM body_weight_measurements").first)
    XCTAssertNil(try row.optionalInteger("muscle_milli_percent"))
    XCTAssertEqual(try row.integer("grams"), 70_000)
    let repo = try fixtureRepository(path: ":memory:")
    let old = BodyWeightMeasurement(id: "a", dayKey: "2026-10-01", grams: 70_000)
    try await repo.saveBodyWeight(old, original: nil, now: now)
    var legacy = try await repo.exportTraining(now: now)
    legacy.version = 15
    XCTAssertEqual(
      try TrainingArchive.decode(JSONEncoder().encode(legacy)).contents.bodyWeights, [old])
    let edited = BodyWeightMeasurement(
      id: old.id, dayKey: old.dayKey, grams: old.grams, muscleMilliPercent: 40_500)
    try await repo.saveBodyWeight(edited, original: old, now: now)
    let archive = try await repo.exportTraining(now: now)
    let destination = try fixtureRepository(path: ":memory:")
    let preview = try await destination.previewArchiveImport(
      TrainingArchive.decode(archive.encoded()), now: now)
    try await destination.applyTrainingImport(preview, now: now)
    let result = try await destination.bodyWeightMeasurements()
    XCTAssertEqual(result, [edited])
    try await destination.saveBodyWeight(old, original: edited, now: now)
    let cleared = try await destination.bodyWeightMeasurements()
    XCTAssertEqual(cleared, [old])
  }
}
