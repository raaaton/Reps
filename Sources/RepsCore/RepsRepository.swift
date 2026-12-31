import Foundation

public actor RepsRepository {
  let database: SQLiteDatabase
  let databasePath: String

  public init(path: String) throws {
    try self.init(path: path, database: SQLiteDatabase(path: path))
  }

  init(path: String, database: sending SQLiteDatabase) throws {
    try TrainingSchema.migrate(database)
    self.database = database
    self.databasePath = path
  }

  public func snapshot() throws -> TrainingSnapshot {
    try applyVerifiedLSitMergeIfNeeded()
    return try database.transaction { try readSnapshot() }
  }

  public func saveSchedule(_ proposed: TrainingSchedule, creating: Bool = false) throws {
    try database.transaction {
      let snapshot = try readSnapshot()
      var schedule = proposed
      schedule.setCounts = schedule.setCounts.filter { schedule.exerciseIDs.contains($0.key) }
      schedule.name = schedule.name.trimmingCharacters(in: .whitespacesAndNewlines)
      let exists = snapshot.schedules.contains(where: { $0.id == schedule.id })
      guard creating ? !exists : exists else {
        throw TrainingError.invalid(
          creating ? "This workout already exists." : "This workout no longer exists.")
      }
      guard !schedule.id.isEmpty, !schedule.name.isEmpty else {
        throw TrainingError.invalid("Enter a workout name.")
      }
      try TrainingText.validate(name: schedule.name, id: schedule.id)
      guard (1...7).contains(schedule.weekday) else {
        throw TrainingError.invalid("Choose a day of the week.")
      }
      guard
        !snapshot.schedules.contains(where: {
          $0.id != schedule.id && $0.weekday == schedule.weekday
        })
      else {
        throw TrainingError.invalid("This day already has a workout. Choose an available day.")
      }
      if let time = schedule.reminderMinutes, !(0..<1440).contains(time) {
        throw TrainingError.invalid("Choose a valid reminder time.")
      }
      guard Set(schedule.exerciseIDs).count == schedule.exerciseIDs.count else {
        throw TrainingError.invalid("Each workout row must have a unique identifier.")
      }
      guard (schedule.assignmentExerciseIDs ?? [:]).keys.allSatisfy(schedule.exerciseIDs.contains),
        schedule.exerciseIDs.allSatisfy({ id in
          snapshot.definition(exerciseID: schedule.exerciseID(for: id)) != nil
        })
      else {
        throw TrainingError.invalid("A selected exercise no longer exists.")
      }
      guard !schedule.isEnabled || !snapshot.exercises(for: schedule).isEmpty else {
        throw TrainingError.invalid(
          "Choose at least one active exercise, or disable this workout.")
      }
      for (id, variantID) in schedule.variantIDs {
        guard schedule.exerciseIDs.contains(id),
          snapshot.variants.contains(where: {
            $0.id == variantID
              && $0.exerciseID
                == snapshot.definition(exerciseID: schedule.exerciseID(for: id))?.parentExerciseID
              && (!$0.isArchived
                || snapshot.schedules.first(where: { $0.id == schedule.id })?.variantIDs[id]
                  == variantID)
          })
        else { throw TrainingError.invalid("Choose an available progression.") }
      }
      let old = snapshot.schedules.first { $0.id == schedule.id }
      for id in schedule.exerciseIDs where old?.exerciseIDs.contains(id) == true {
        guard old?.exerciseID(for: id) == schedule.exerciseID(for: id) else {
          throw TrainingError.invalid("Remove the old exercise row before replacing it.")
        }
      }
      guard schedule.setCounts.keys.allSatisfy({ schedule.exerciseIDs.contains($0) }),
        schedule.setCounts.values.allSatisfy({ (1...1000).contains($0) })
      else {
        throw TrainingError.invalid("Choose between 1 and 1000 sets for each exercise.")
      }
      let values: [SQLValue] = [
        .text(schedule.name), .integer(schedule.weekday), .integer(schedule.isEnabled ? 1 : 0),
        schedule.reminderMinutes.map(SQLValue.integer) ?? .null, .text(schedule.id),
      ]
      try database.execute(
        creating
          ? "INSERT INTO schedules(name,weekday,enabled,reminder_minutes,id) VALUES(?,?,?,?,?)"
          : "UPDATE schedules SET name=?,weekday=?,enabled=?,reminder_minutes=? WHERE id=?", values)
      var baseGoals: [String: ExerciseGoal] = [:]
      for assignment in try database.query(
        "SELECT assignment_id,goal_payload FROM schedule_exercises WHERE schedule_id=?",
        [.text(schedule.id)])
      {
        if let payload = try assignment.optionalText("goal_payload") {
          baseGoals[try assignment.text("assignment_id")] = try ExerciseGoal.decode(payload)
        }
      }
      try database.execute(
        "DELETE FROM schedule_exercises WHERE schedule_id=?", [.text(schedule.id)])
      for (position, id) in schedule.exerciseIDs.enumerated() {
        try database.execute(
          "INSERT INTO schedule_exercises(schedule_id,assignment_id,exercise_id,position,set_count,goal_payload) VALUES(?,?,?,?,?,?)",
          [
            .text(schedule.id), .text(id), .text(schedule.exerciseID(for: id)), .integer(position),
            .integer(schedule.setCounts[id] ?? old?.setCounts[id] ?? 4),
            try baseGoals[id].map { goal in
              var definition = goal.definition
              definition.setCount = schedule.setCounts[id] ?? old?.setCounts[id] ?? 4
              return try ExerciseGoal.encode(goal.resized(to: definition))
            } ?? .null,
          ])
      }
      for id in schedule.exerciseIDs {
        if let variantID = schedule.variantIDs[id] {
          try database.execute(
            "INSERT INTO schedule_variants VALUES(?,?,?)",
            [.text(schedule.id), .text(id), .text(variantID)])
        }
      }
      for item in snapshot.variantGoals where item.scheduleID == schedule.id {
        let counts = schedule.exerciseIDs.compactMap { id -> Int? in
          guard
            snapshot.plannedExercise(in: schedule, assignmentID: id)?.variantID
              == item.variantID
          else { return nil }
          return schedule.setCounts[id]
        }
        if let count = counts.max() {
          var target = item.goal.definition
          target.setCount = count
          try database.execute(
            "UPDATE variant_goals SET payload=? WHERE variant_id=? AND schedule_id=?",
            [
              try ExerciseGoal.encode(item.goal.resized(to: target)), .text(item.variantID),
              .text(item.scheduleID),
            ])
        }
      }
      try writeScheduleSkills(schedule)
      try AttendancePlan.record(database)
      let added = schedule.exerciseIDs.filter { !(old?.exerciseIDs.contains($0) ?? false) }
      if !added.isEmpty {
        try LatestExerciseGoals.update(
          database, exerciseIDs: Set(added.map(schedule.exerciseID(for:))),
          scheduleIDs: [schedule.id],
          assignmentIDs: Set(added))
      }
    }
  }

  public func saveExercise(
    _ proposed: TrainingExercise, newBarWeight: Int? = nil, repetitionRange: ClosedRange<Int>? = nil
  ) throws {
    let exercise = try proposed.validated()
    try database.transaction {
      var snapshot = try readSnapshot()
      let oldParentName = snapshot.exercises.first(where: { $0.id == exercise.id })?.name
      guard !snapshot.archivedExercises.contains(where: { $0.id == exercise.id }) else {
        throw TrainingError.invalid("This exercise has been archived. Add a new exercise instead.")
      }
      if let index = snapshot.exercises.firstIndex(where: { $0.id == exercise.id }) {
        snapshot.exercises[index] = exercise
      } else {
        snapshot.exercises.append(exercise)
      }
      guard
        !snapshot.schedules.contains(where: { $0.isEnabled && snapshot.exercises(for: $0).isEmpty })
      else {
        throw TrainingError.invalid(
          "This is the last exercise in an enabled workout. Edit or disable that workout in Workouts first."
        )
      }
      if exercise.dumbbellMode != nil {
        guard exercise.barEnabled != true, try WeightLimitPreference.handleGrams(database) != nil
        else { throw TrainingError.invalid("Set the handle weight before choosing dumbbells.") }
      }
      if exercise.barEnabled == true {
        if let newBarWeight { try writeBarWeight(grams: newBarWeight) }
        guard try WeightLimitPreference.barGrams(database) != nil else {
          throw TrainingError.invalid("Enter the bar weight before enabling it.")
        }
      }
      let values: [SQLValue] = [
        .text(exercise.name), .text(exercise.tracking.rawValue), .integer(exercise.setCount),
        exercise.minimumReps.map(SQLValue.integer) ?? .null,
        exercise.maximumReps.map(SQLValue.integer) ?? .null,
        exercise.durationSeconds.map(SQLValue.integer) ?? .null,
        .integer(exercise.isEnabled ? 1 : 0), exercise.bodyWeightPercentage.sql,
        exercise.barEnabled == true ? .integer(1) : .null, exercise.restOverride.sql,
        (exercise.dumbbellMode?.rawValue).sql,
        .text(exercise.id),
      ]
      if try database.query("SELECT id FROM exercises WHERE id=?", [.text(exercise.id)]).isEmpty {
        try database.execute(
          """
          INSERT INTO exercises(name,tracking,set_count,minimum_reps,maximum_reps,duration_seconds,enabled,body_weight_percentage,bar_enabled,rest_override,dumbbell_mode,id,position)
          VALUES(?,?,?,?,?,?,?,?,?,?,?,?,(SELECT COALESCE(MAX(position),-1)+1 FROM exercises))
          """, values)
      } else {
        try database.execute(
          "UPDATE exercises SET name=?,tracking=?,set_count=?,minimum_reps=?,maximum_reps=?,duration_seconds=?,enabled=?,body_weight_percentage=?,bar_enabled=?,rest_override=?,dumbbell_mode=? WHERE id=?",
          values)
      }
      var base =
        snapshot.variants.first(where: { $0.id == ExerciseVariant.baseID(for: exercise.id) })
        ?? ExerciseVariant.base(for: exercise)
      if base.name == oldParentName { base.name = exercise.name }
      base.tracking = exercise.tracking
      base.minimumReps = exercise.minimumReps
      base.maximumReps = exercise.maximumReps
      base.durationSeconds = exercise.durationSeconds
      try writeVariant(base)
      try SharedRepetitions.normalize(
        database, exerciseID: exercise.id,
        range: exercise.tracking == .duration ? repetitionRange : nil)
      try GoalReconciliation.update(for: exercise, database: database)
    }
  }

  public func saveRest(seconds: Int) throws {
    guard seconds > 0 else {
      throw TrainingError.invalid("Choose a positive rest duration.")
    }
    try database.execute("UPDATE preferences SET rest_seconds=? WHERE id=1", [.integer(seconds)])
  }

  public func saveStretching(enabled: Bool) throws {
    try database.transaction {
      try database.execute(
        "UPDATE preferences SET stretching_enabled=? WHERE id=1", [.integer(enabled ? 1 : 0)])
    }
  }

  public func deleteSchedule(id: String) throws {
    try database.transaction {
      // Foreign keys remove this schedule's assignments, never the exercise catalogue.
      try database.execute("DELETE FROM variant_goals WHERE schedule_id=?", [.text(id)])
      try database.execute("DELETE FROM schedules WHERE id=?", [.text(id)])
      try AttendancePlan.record(database)
    }
  }

  public func deleteExercise(id: String) throws {
    try database.transaction {
      try removeCatalogueExercise(id: id, snapshot: readSnapshot())
    }
  }

  func removeCatalogueExercise(id: String, snapshot: TrainingSnapshot) throws {
    let emptied = snapshot.schedulesEmptied(removingExerciseID: id)
    try database.execute(
      "DELETE FROM schedule_exercises WHERE exercise_id=? OR exercise_id IN (SELECT source_id FROM exercise_identity_aliases WHERE exercise_id=?)",
      [.text(id), .text(id)])
    for schedule in emptied {
      try database.execute("UPDATE schedules SET enabled=0 WHERE id=?", [.text(schedule.id)])
    }
    if !emptied.isEmpty { try AttendancePlan.record(database) }
    try database.execute(
      "DELETE FROM exercises WHERE id=? OR id IN (SELECT source_id FROM exercise_identity_aliases WHERE exercise_id=?)",
      [.text(id), .text(id)])
  }

  func readSnapshot() throws -> TrainingSnapshot {
    let exercises = try database.query("SELECT * FROM exercises ORDER BY position").map(
      TrainingExercise.read)
    let schedules = try database.query("SELECT * FROM schedules ORDER BY weekday").map { row in
      let id = try row.text("id")
      let assignments = try database.query(
        "SELECT * FROM schedule_exercises WHERE schedule_id=? ORDER BY position", [.text(id)])
      let exerciseIDs = try assignments.map { try $0.text("assignment_id") }
      let setCounts = try Dictionary(
        uniqueKeysWithValues: assignments.map {
          (try $0.text("assignment_id"), try $0.integer("set_count"))
        })
      var goals: [String: ExerciseGoal] = [:]
      for assignment in assignments {
        if let payload = try assignment.optionalText("goal_payload") {
          goals[try assignment.text("exercise_id")] = try ExerciseGoal.decode(payload)
        }
      }
      let skillBlocks = try readScheduleSkills(id: id)
      var schedule = TrainingSchedule(
        id: id, name: try row.text("name"), weekday: try row.integer("weekday"),
        isEnabled: try row.integer("enabled") == 1,
        reminderMinutes: try row.optionalInteger("reminder_minutes"), exerciseIDs: exerciseIDs,
        setCounts: setCounts, goals: goals, skills: skillBlocks.blocks,
        skillPlacement: skillBlocks.placement)
      for assignment in assignments {
        let assignmentID = try assignment.text("assignment_id")
        let exerciseID = try assignment.text("exercise_id")
        if assignmentID != exerciseID {
          var mapping = schedule.assignmentExerciseIDs ?? [:]
          mapping[assignmentID] = exerciseID
          schedule.assignmentExerciseIDs = mapping
        }
      }
      for selection in try database.query(
        "SELECT assignment_id,variant_id FROM schedule_variants WHERE schedule_id=?", [.text(id)])
      {
        schedule.variantIDs[try selection.text("assignment_id")] = try selection.text("variant_id")
      }
      schedule.baseGoals = goals
      return schedule
    }
    guard let rest = try database.query("SELECT * FROM preferences WHERE id=1").first
    else { throw TrainingError.storage }
    var snapshot = TrainingSnapshot(
      exercises: exercises, schedules: schedules, restSeconds: try rest.integer("rest_seconds"),
      weightItems: try readWeightItems(), goals: try readGoals(),
      stretchingEnabled: try rest.integer("stretching_enabled") == 1,
      skills: try readSkills(), skillProgress: try readSkillProgress(),
      maximumWeightObjects: try rest.integer("maximum_weight_objects"),
      backpackWeightGrams: try rest.integer("backpack_weight_grams"),
      archivedExercises: try readArchivedExercises(),
      barWeightGrams: try rest.optionalInteger("bar_weight_grams"))
    snapshot.handleWeightGrams = try WeightLimitPreference.handleGrams(database)
    snapshot.maximumPlatesPerEnd = try WeightLimitPreference.maximumPlates(database)
    snapshot.variants = try readVariants()
    snapshot.variantGoals = try database.query(
      "SELECT * FROM variant_goals ORDER BY variant_id,schedule_id"
    ).map {
      VariantGoal(
        variantID: try $0.text("variant_id"), scheduleID: try $0.text("schedule_id"),
        goal: try ExerciseGoal.decode($0.text("payload")))
    }
    snapshot.identityAliases = try database.query(
      "SELECT * FROM exercise_identity_aliases ORDER BY source_id"
    ).map {
      ExerciseIdentityAlias(
        sourceID: try $0.text("source_id"), exerciseID: try $0.text("exercise_id"),
        variantID: try $0.text("variant_id"))
    }
    snapshot.exercises.removeAll { exercise in
      snapshot.identityAliases.contains {
        $0.sourceID == exercise.id && $0.exerciseID != exercise.id
      }
    }
    snapshot.completedExerciseMerges = try database.query(
      "SELECT id FROM targeted_exercise_merges ORDER BY id"
    ).map { try $0.text("id") }
    for index in snapshot.schedules.indices {
      let schedule = snapshot.schedules[index]
      for id in schedule.exerciseIDs {
        guard let target = snapshot.plannedExercise(in: schedule, assignmentID: id) else {
          continue
        }
        let parentID = target.parentExerciseID
        let isBase = target.variantID == ExerciseVariant.baseID(for: parentID)
        if isBase && target.id == parentID { continue }
        let goal =
          try (isBase ? schedule.baseGoals[parentID] : nil)
          ?? variantGoal(variantID: target.variantID, scheduleID: schedule.id)
        snapshot.schedules[index].goals[id] = goal?.assigned(to: target)
      }
    }
    snapshot.attendancePlan = try Dictionary(
      uniqueKeysWithValues: database.query("SELECT day,mask FROM attendance_plan").map {
        (try $0.text("day"), try $0.integer("mask"))
      })
    return snapshot
  }
}
