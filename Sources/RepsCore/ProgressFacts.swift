import Foundation

public enum ProgressFact: Equatable, Sendable {
  case repetitionsAdded(Int, grams: Int)
  case durationAdded(Int, grams: Int)
  case effortLower(from: Int, to: Int)
  case reserveHigher(from: WorkoutRIR, to: WorkoutRIR, tracking: TrackingMode)
  case loadChanged(from: Int, to: Int)
}
public enum ProgressFacts {
  static func comparable(
    current: WorkoutExercise, previous: WorkoutExercise, restSeconds: Int, previousRestSeconds: Int
  ) -> Bool {
    guard
      (current.definition.restOverride ?? restSeconds)
        == (previous.definition.restOverride ?? previousRestSeconds),
      current.definition.parentExerciseID == previous.definition.parentExerciseID,
      current.definition.variantID == previous.definition.variantID,
      current.definition.tracking == previous.definition.tracking,
      (current.definition.barEnabled == true) == (previous.definition.barEnabled == true),
      current.sets.count == previous.sets.count, !current.sets.isEmpty,
      current.sets.count == current.definition.setCount,
      previous.sets.count == previous.definition.setCount,
      let weight = current.sets.first.flatMap(\.totalWeightGrams),
      let oldWeight = previous.sets.first.flatMap(\.totalWeightGrams),
      weight >= 0, oldWeight >= 0,
      current.sets.allSatisfy({ $0.totalWeightGrams == weight }),
      previous.sets.allSatisfy({ $0.totalWeightGrams == oldWeight })
    else { return false }
    return true
  }
  public static func compare(
    current: WorkoutExercise, previous: WorkoutExercise?, restSeconds: Int, previousRestSeconds: Int
  ) -> [ProgressFact] {
    guard let previous,
      comparable(
        current: current, previous: previous, restSeconds: restSeconds,
        previousRestSeconds: previousRestSeconds),
      let weight = current.sets.first.flatMap(\.totalWeightGrams),
      let oldWeight = previous.sets.first.flatMap(\.totalWeightGrams)
    else { return [] }
    if weight > oldWeight { return [.loadChanged(from: oldWeight, to: weight)] }
    guard weight == oldWeight else { return [] }
    func total(_ sets: [WorkoutSet]) -> Int? {
      var result = 0
      for set in sets {
        let value = current.definition.tracking == .repetitions ? set.repetitions : set.durationMS
        guard let value, value > 0 else { return nil }
        let (sum, overflow) = result.addingReportingOverflow(value)
        guard !overflow else { return nil }
        result = sum
      }
      return result
    }
    guard let count = total(current.sets), let oldCount = total(previous.sets) else { return [] }
    var facts: [ProgressFact] = []
    if count > oldCount {
      facts.append(
        current.definition.tracking == .repetitions
          ? .repetitionsAdded(count - oldCount, grams: weight)
          : .durationAdded(count - oldCount, grams: weight))
    }
    if count >= oldCount, let feeling = current.feelingTenths,
      let previousFeeling = previous.feelingTenths
    {
      if let reserve = WorkoutRIR(rawValue: feeling),
        let oldReserve = WorkoutRIR(rawValue: previousFeeling), reserve.code > oldReserve.code
      {
        facts.append(
          .reserveHigher(from: oldReserve, to: reserve, tracking: current.definition.tracking))
      } else if (0...100).contains(feeling), (0...100).contains(previousFeeling),
        feeling < previousFeeling
      {
        facts.append(.effortLower(from: previousFeeling, to: feeling))
      }
    }
    return facts
  }
}
public struct ExerciseReport: Identifiable, Sendable {
  public var id: String { exerciseID }
  public let exerciseID: String
  public let name: String
  public let facts: [ProgressFact]
}
extension RepsRepository {
  public func progressReports(workoutID: String) throws -> [ExerciseReport] {
    try database.transaction {
      let current = try readWorkout(id: workoutID)
      guard current.status == .completed, current.scheduleID != "manual" else { return [] }
      return try current.exercises.map { exercise in
        let rows = try database.query(
          "SELECT e.*,w.rest_seconds FROM workout_exercises e JOIN workouts w ON e.workout_id=w.id WHERE (e.catalogue_id=? OR e.catalogue_id IN (SELECT source_id FROM exercise_identity_aliases WHERE exercise_id=?) OR e.id IN (SELECT v.exercise_id FROM workout_variants v JOIN exercise_variants d ON d.id=v.variant_id WHERE d.exercise_id=?)) AND COALESCE((SELECT variant_id FROM workout_variants v WHERE v.exercise_id=e.id),e.catalogue_id||':base')=? AND w.status='completed' AND w.schedule_id!='manual' AND (w.day_key<? OR (w.day_key=? AND (w.started_at<? OR (w.started_at=? AND w.rowid<(SELECT rowid FROM workouts WHERE id=?))))) ORDER BY w.day_key DESC,w.started_at DESC,w.rowid DESC,e.position DESC",
          [
            .text(exercise.definition.parentExerciseID),
            .text(exercise.definition.parentExerciseID),
            .text(exercise.definition.parentExerciseID), .text(exercise.definition.variantID),
            .text(current.dayKey), .text(current.dayKey),
            .integer(current.startedAt), .integer(current.startedAt), .text(current.id),
          ]
        )
        var previous: WorkoutExercise?
        var previousRest = 0
        for row in rows {
          let candidate = try readExercise(row)
          let rest = try row.integer("rest_seconds")
          if ProgressFacts.comparable(
            current: exercise, previous: candidate, restSeconds: current.restSeconds,
            previousRestSeconds: rest)
          {
            previous = candidate
            previousRest = rest
            break
          }
        }
        return ExerciseReport(
          exerciseID: exercise.definition.id, name: exercise.definition.displayName,
          facts: ProgressFacts.compare(
            current: exercise, previous: previous, restSeconds: current.restSeconds,
            previousRestSeconds: previousRest))
      }
    }
  }
}
