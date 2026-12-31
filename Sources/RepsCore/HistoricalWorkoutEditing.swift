import Foundation

public struct ExercisePerformance: Identifiable, Equatable, Sendable {
  public var id: String { exercise.id }
  public let workoutID: String
  public let workoutName: String
  public let dayKey: String
  public let status: WorkoutStatus
  public let exercise: WorkoutExercise
  public var restSeconds: Int? = nil
}

extension RepsRepository {
  public func historyExercises() throws -> [TrainingExercise] {
    try database.transaction {
      let rows = try database.query(
        "SELECT e.* FROM workout_exercises e JOIN workouts w ON e.workout_id=w.id WHERE w.status!='active' ORDER BY w.day_key DESC,w.started_at DESC,w.rowid DESC,e.position"
      )
      let snapshot = try readSnapshot()
      var seen = Set<String>()
      return try rows.compactMap { row in
        let sourceID = try row.text("catalogue_id")
        let id =
          snapshot.identityAliases.first(where: { $0.sourceID == sourceID })?.exerciseID ?? sourceID
        guard seen.insert(id).inserted else { return nil }
        return try (snapshot.exercises + snapshot.archivedExercises).first(where: { $0.id == id })
          ?? (try readExercise(row).definition)
      }
    }
  }
  public func exerciseHistory(exerciseID: String, variantID: String? = nil) throws
    -> [ExercisePerformance]
  {
    try database.transaction {
      try database.query(
        "SELECT e.*,w.id AS session_id,w.name AS session_name,w.day_key,w.status,w.schedule_id,w.rest_seconds FROM workout_exercises e JOIN workouts w ON e.workout_id=w.id WHERE (e.catalogue_id=? OR e.catalogue_id IN (SELECT source_id FROM exercise_identity_aliases WHERE exercise_id=?) OR e.id IN (SELECT v.exercise_id FROM workout_variants v JOIN exercise_variants d ON d.id=v.variant_id WHERE d.exercise_id=?)) AND (? IS NULL OR COALESCE((SELECT variant_id FROM workout_variants v WHERE v.exercise_id=e.id),e.catalogue_id||':base')=?) AND w.status!='active' ORDER BY w.day_key DESC,w.started_at DESC,w.rowid DESC,e.position DESC",
        [
          .text(exerciseID), .text(exerciseID), .text(exerciseID),
          variantID.map(SQLValue.text) ?? .null,
          variantID.map(SQLValue.text) ?? .null,
        ]
      ).map { row in
        guard let status = WorkoutStatus(rawValue: try row.text("status")) else {
          throw TrainingError.storage
        }
        return ExercisePerformance(
          workoutID: try row.text("session_id"), workoutName: try row.text("session_name"),
          dayKey: try row.text("day_key"), status: status, exercise: try readExercise(row),
          restSeconds: try row.text("schedule_id") == "manual"
            ? nil : row.optionalInteger("rest_override") ?? row.integer("rest_seconds"))
      }
    }
  }

  public func updateHistoricalWorkout(
    _ draft: ManualWorkout, original: WorkoutSession, now: Int, calendar: Calendar = .current
  ) throws {
    try WorkoutClock.validate(now)
    try WorkoutClock.validate(draft.performedAt)
    let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard draft.id == original.id, !name.isEmpty, draft.performedAt <= now,
      !draft.exercises.isEmpty
    else {
      throw TrainingError.invalid("Check the workout name, past date and exercises.")
    }
    try TrainingText.validate(name: name, id: draft.id)
    try database.transaction {
      let stored = try readWorkout(id: draft.id)
      guard stored.status != .active, stored == original else {
        throw TrainingError.invalid(
          "This workout has changed. Close the editor and open it again.")
      }
      let snapshot = try readSnapshot()
      let decisions = try database.query(
        """
        SELECT d.* FROM workout_goal_decisions d JOIN workout_exercises e ON d.exercise_id=e.id
        WHERE e.workout_id=?
        """, [.text(draft.id)])
      let recordedRests = try database.query(
        "SELECT * FROM workout_rests WHERE workout_id=? ORDER BY rowid", [.text(draft.id)])
      let previousOccurrences = try draft.exercises.map { entry -> WorkoutExercise? in
        let matches = stored.exercises.filter { $0.definition.id == entry.catalogueID }
        guard let occurrenceID = entry.occurrenceID else {
          guard matches.count <= 1 else {
            throw TrainingError.invalid("Open the editor again to identify the repeated exercise.")
          }
          return matches.first
        }
        guard let match = matches.first(where: { $0.id == occurrenceID }) else {
          throw TrainingError.invalid("This exercise row has changed. Open the editor again.")
        }
        return match
      }
      let retainedIDs = previousOccurrences.compactMap { $0?.id }
      guard Set(retainedIDs).count == retainedIDs.count else {
        throw TrainingError.invalid("Each recorded exercise can be edited only once.")
      }
      let definitions = try zip(draft.exercises, previousOccurrences).map {
        entry, prior -> TrainingExercise in
        let captured =
          prior?.definition
          ?? snapshot.exercises.first { $0.id == entry.catalogueID }
        guard let captured else {
          throw TrainingError.invalid("A selected exercise is no longer available.")
        }
        let definition = try snapshot.historicalDefinition(
          captured, selecting: entry.variantID ?? captured.variantID)
        guard definition.tracking == entry.tracking else {
          throw TrainingError.invalid(
            "A selected exercise is no longer available or its tracking mode changed.")
        }
        guard
          entry.feelingTenths.map({ WorkoutRIR.isValidEffort($0) })
            ?? (stored.status == .cancelled),
          !entry.sets.isEmpty || stored.status == .cancelled
        else {
          throw TrainingError.invalid(
            "Enter the sets and Feeling for each completed exercise.")
        }
        var sourceIDs = Set<String>()
        for set in entry.sets {
          let valid =
            entry.tracking == .repetitions
            ? (set.repetitions ?? 0) > 0 && set.durationMS == nil
            : (set.durationMS ?? 0) > 0 && set.repetitions == nil
          guard valid, set.weightGrams >= 0 else {
            throw TrainingError.invalid("Check each result and its added weight.")
          }
          if let source = set.sourceID {
            guard sourceIDs.insert(source).inserted,
              prior?.sets
                .contains(where: { $0.id == source }) == true
            else {
              throw TrainingError.invalid("A set has changed. Open the editor again.")
            }
          }
        }
        return definition
      }
      // Date is a calendar record. Original timestamps/status/schedule remain forensic facts.
      let dayKey = WorkoutClock.dayKey(draft.performedAt, calendar: calendar)
      try database.execute(
        "UPDATE workouts SET name=?,day_key=? WHERE id=?",
        [
          .text(name), .text(dayKey),
          .text(draft.id),
        ])
      try database.execute("DELETE FROM workout_rests WHERE workout_id=?", [.text(draft.id)])
      try database.execute("DELETE FROM workout_exercises WHERE workout_id=?", [.text(draft.id)])
      for (position, entry) in draft.exercises.enumerated() {
        let definition = definitions[position]
        let prior = previousOccurrences[position]
        let exerciseID = prior?.id ?? UUID().uuidString
        let pending = prior.flatMap { entry.preservesDecision(for: $0) ? $0 : nil }
        try database.execute(
          "INSERT INTO workout_exercises VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
          [
            .text(exerciseID), .text(draft.id), .text(definition.id), .text(definition.name),
            .text(definition.tracking.rawValue), .integer(definition.setCount),
            definition.minimumReps.map(SQLValue.integer) ?? .null,
            definition.maximumReps.map(SQLValue.integer) ?? .null,
            definition.durationSeconds.map(SQLValue.integer) ?? .null, .integer(position),
            WorkoutRIR.legacySQL(entry.feelingTenths),
            pending?.setStartedAt.map(SQLValue.integer) ?? .null,
            pending?.setWeightGrams.map(SQLValue.integer) ?? .null,
            pending?.setEndedAt.map(SQLValue.integer) ?? .null,
            try WeightInventory.encode(pending?.setComponents), definition.bodyWeightPercentage.sql,
            (prior?.definition ?? definition).barEnabled == true ? .integer(1) : .null,
            WorkoutRIR.rirSQL(entry.feelingTenths), prior?.assignmentID.map(SQLValue.text) ?? .null,
            (prior?.definition.restOverride).sql,
            ((prior?.definition ?? definition).dumbbellMode?.rawValue).sql,
          ])
        try writeWorkoutVariant(definition, occurrenceID: exerciseID, locked: true)
        if let prior, definition.variantID == prior.definition.variantID, let goal = prior.goal {
          try writeWorkoutGoal(goal, exerciseID: exerciseID)
        }
        if let prior, entry.preservesDecision(for: prior),
          let decision = try decisions.first(where: { try $0.text("exercise_id") == prior.id })
        {
          try database.execute(
            "INSERT INTO workout_goal_decisions(exercise_id,goal_payload) VALUES(?,?)",
            [
              .text(exerciseID),
              try decision.optionalText("goal_payload").map(SQLValue.text) ?? .null,
            ])
        }
        let bodyWeight = try bodyWeightLoad(
          percentage: currentBodyWeightPercentage(for: definition), on: dayKey)
        for (index, set) in entry.sets.enumerated() {
          let previous = prior?.sets.first { $0.id == set.sourceID }
          let components = previous?.weightGrams == set.weightGrams ? previous?.components : nil
          try validateTotalLoad(added: set.weightGrams, bodyWeight: bodyWeight)
          try database.execute(
            "INSERT INTO workout_sets VALUES(?,?,?,?,?,?,?,?,?)",
            [
              .text(previous?.id ?? UUID().uuidString), .text(exerciseID), .integer(index + 1),
              set.repetitions.map(SQLValue.integer) ?? .null,
              set.durationMS.map(SQLValue.integer) ?? .null, .integer(set.weightGrams),
              .integer(previous?.completedAt ?? draft.performedAt),
              try WeightInventory.encode(components), bodyWeight.sql,
            ])
        }
      }
      for rest in recordedRests {
        let occurrenceID = try rest.text("exercise_id")
        guard let prior = stored.exercises.first(where: { $0.id == occurrenceID }),
          let position = previousOccurrences.firstIndex(where: { $0?.id == occurrenceID })
        else { continue }
        let entry = draft.exercises[position]
        let number = try rest.integer("after_set")
        if number > 0 {
          // Retain a recorded rest only while the same source set occupies its slot.
          guard prior.sets.indices.contains(number - 1), entry.sets.indices.contains(number - 1),
            entry.sets[number - 1].sourceID == prior.sets[number - 1].id
          else { continue }
        }
        try database.execute(
          "INSERT INTO workout_rests VALUES(?,?,?,?,?,?,?)",
          [
            .text(try rest.text("id")), .text(draft.id), .text(occurrenceID), .integer(number),
            .text(try rest.text("status")),
            try rest.optionalInteger("deadline").map(SQLValue.integer) ?? .null,
            try rest.optionalInteger("remaining_ms").map(SQLValue.integer) ?? .null,
          ])
      }
    }
  }
}

extension ManualWorkoutExercise {
  fileprivate func preservesDecision(for prior: WorkoutExercise) -> Bool {
    (variantID ?? prior.definition.variantID) == prior.definition.variantID
      && tracking == prior.definition.tracking && feelingTenths == prior.feelingTenths
      && sets.count == prior.sets.count
      && zip(sets, prior.sets).allSatisfy { proposed, stored in
        proposed.sourceID == stored.id && proposed.repetitions == stored.repetitions
          && proposed.durationMS == stored.durationMS && proposed.weightGrams == stored.weightGrams
      }
  }
}
