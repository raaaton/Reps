import Foundation

extension RepsRepository {
  public func bodyWeightMeasurements() throws -> [BodyWeightMeasurement] {
    try database.query("SELECT * FROM body_weight_measurements ORDER BY day_key,id").map(
      readBodyWeight)
  }

  func readBodyWeight(_ row: SQLRow) throws -> BodyWeightMeasurement {
    BodyWeightMeasurement(
      id: try row.text("id"), dayKey: try row.text("day_key"), grams: try row.integer("grams"))
  }

  func bodyWeightLoad(percentage: Int?, on dayKey: String) throws -> Int? {
    guard let percentage, percentage > 0,
      let row = try database.query(
        "SELECT grams FROM body_weight_measurements WHERE day_key<=? ORDER BY day_key DESC LIMIT 1",
        [.text(dayKey)]
      ).first
    else { return nil }
    let grams = try row.integer("grams")
    return grams / 100 * percentage + (grams % 100 * percentage + 50) / 100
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
          ? "INSERT INTO body_weight_measurements(day_key,grams,id) VALUES(?,?,?)"
          : "UPDATE body_weight_measurements SET day_key=?,grams=? WHERE id=?",
        [.text(proposed.dayKey), .integer(proposed.grams), .text(proposed.id)])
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
