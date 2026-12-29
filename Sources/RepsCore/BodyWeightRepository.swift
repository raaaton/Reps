import Foundation

extension RepsRepository {
  public func bodyWeightMeasurements() throws -> [BodyWeightMeasurement] {
    try database.query("SELECT * FROM body_weight_measurements ORDER BY day_key,id").map(
      readBodyWeight)
  }

  func readBodyWeight(_ row: SQLRow) throws -> BodyWeightMeasurement {
    BodyWeightMeasurement(
      id: try row.text("id"), dayKey: try row.text("day_key"), grams: try row.integer("grams"),
      muscleMilliPercent: try row.optionalInteger("muscle_milli_percent"))
  }

  func bodyWeightLoad(percentage: Int?, on dayKey: String) throws -> Int? {
    guard let percentage, percentage > 0,
      let row = try database.query(
        """
        WITH nearest_before AS (
          SELECT day_key, grams FROM body_weight_measurements
          WHERE day_key <= ? ORDER BY day_key DESC LIMIT 1
        ), nearest_after AS (
          SELECT day_key, grams FROM body_weight_measurements
          WHERE day_key > ? ORDER BY day_key LIMIT 1
        ), candidates AS (
          SELECT * FROM nearest_before
          UNION ALL
          SELECT * FROM nearest_after
        )
        SELECT grams FROM candidates ORDER BY abs(julianday(day_key) - julianday(?)), day_key LIMIT 1
        """, [.text(dayKey), .text(dayKey), .text(dayKey)]
      ).first
    else { return nil }
    let grams = try row.integer("grams")
    return grams / 100 * percentage + (grams % 100 * percentage + 50) / 100
  }

  func currentBodyWeightPercentage(for definition: TrainingExercise) throws -> Int? {
    let parentID = definition.parentExerciseID
    guard
      let row = try database.query(
        """
        WITH parent(id) AS (
          SELECT COALESCE((SELECT exercise_id FROM exercise_identity_aliases WHERE source_id=?), ?)
        )
        SELECT e.id AS active_id, e.body_weight_percentage, a.payload AS archived
        FROM parent
        LEFT JOIN exercises e ON e.id=parent.id
        LEFT JOIN archived_exercises a ON a.id=parent.id
        """, [.text(parentID), .text(parentID)]
      ).first
    else { throw TrainingError.storage }
    if try row.optionalText("active_id") != nil {
      return try row.optionalInteger("body_weight_percentage")
    }
    if let payload = try row.optionalText("archived") {
      return try JSONDecoder().decode(TrainingExercise.self, from: Data(payload.utf8))
        .bodyWeightPercentage
    }
    return definition.bodyWeightPercentage
  }

  func validateTotalLoad(added: Int, bodyWeight: Int?) throws {
    guard !added.addingReportingOverflow(bodyWeight ?? 0).overflow else {
      throw TrainingError.invalid("The total load is too large. Check the added weight.")
    }
  }

  public func saveBodyWeight(
    _ proposed: BodyWeightMeasurement, original: BodyWeightMeasurement?, now: Int,
    calendar: Calendar = .current
  ) throws {
    _ = try proposed.validated(now: now, calendar: calendar)
    try database.transaction {
      let current = try database.query(
        "SELECT * FROM body_weight_measurements WHERE id=?", [.text(proposed.id)]
      ).first.map(readBodyWeight)
      guard original.map({ $0.id == proposed.id }) ?? true, current == original else {
        throw TrainingError.invalid("This measurement has changed. Open it again before saving.")
      }
      let occupied = try database.query(
        "SELECT id FROM body_weight_measurements WHERE day_key=? AND id!=?",
        [.text(proposed.dayKey), .text(proposed.id)])
      guard occupied.isEmpty else {
        throw TrainingError.invalid("A weight is already recorded for this date. Open it to edit.")
      }
      try database.execute(
        original == nil
          ? "INSERT INTO body_weight_measurements(day_key,grams,muscle_milli_percent,id) VALUES(?,?,?,?)"
          : "UPDATE body_weight_measurements SET day_key=?,grams=?,muscle_milli_percent=? WHERE id=?",
        [
          .text(proposed.dayKey), .integer(proposed.grams),
          proposed.muscleMilliPercent.map(SQLValue.integer) ?? .null, .text(proposed.id),
        ])
    }
  }

  public func deleteBodyWeight(_ original: BodyWeightMeasurement) throws {
    try database.transaction {
      let current = try database.query(
        "SELECT * FROM body_weight_measurements WHERE id=?", [.text(original.id)]
      ).first.map(readBodyWeight)
      guard current == original else {
        throw TrainingError.invalid("This measurement has changed. Open it again before deleting.")
      }
      try database.execute("DELETE FROM body_weight_measurements WHERE id=?", [.text(original.id)])
    }
  }
}
