import Foundation

extension TrainingTransfer {
  static func text(_ value: String, limit: Int = 4096) throws {
    guard TrainingText.isValid(value, limit: limit) else { throw invalid }
  }
  static func unique(_ ids: [String]) throws {
    guard Set(ids).count == ids.count else { throw invalid }
    for id in ids { try text(id, limit: 256) }
  }
  static func components(_ items: [LoadComponent]?, grams: Int) throws {
    guard grams >= 0 else { throw invalid }
    guard let items else { return }
    guard items.count <= 1000 else { throw invalid }
    try unique(items.map(\.id))
    var sum = 0
    for item in items {
      try text(item.name)
      let (next, overflow) = sum.addingReportingOverflow(item.grams)
      guard item.grams > 0, (1...1000).contains(item.quantity),
        item.grams % item.quantity == 0, !overflow
      else { throw invalid }
      sum = next
    }
    guard sum == grams else { throw invalid }
  }
  static func definition(_ value: TrainingExercise) throws {
    try text(value.id, limit: 256)
    try text(value.name)
    if let variant = value.variant {
      guard try variant.validated() == variant else {
        throw invalid
      }
    }
    guard try value.validated() == value else { throw invalid }
  }
  static func goal(_ value: ExerciseGoal) throws {
    _ = try value.validated()
    try components(value.load.components, grams: value.load.grams)
  }
  private static func canonicalDate(_ value: String) -> Bool {
    let bytes = Array(value.utf8)
    guard bytes.count == 10, bytes[4] == 45, bytes[7] == 45 else { return false }
    return bytes.enumerated().allSatisfy {
      $0.offset == 4 || $0.offset == 7 || (48...57).contains($0.element)
    }
  }
  static func workouts(_ records: [WorkoutSession], now: Int? = nil, allowActive: Bool = false)
    throws
  {
    guard records.count <= 10000, records.flatMap(\.exercises).count <= 100000,
      records.flatMap(\.exercises).flatMap(\.sets).count <= 100000
    else { throw invalid }
    try unique(records.map(\.id))
    try unique(records.flatMap(\.exercises).map(\.id))
    try unique(records.flatMap(\.exercises).flatMap(\.sets).map(\.id))
    for workout in records {
      try text(workout.name)
      try text(workout.scheduleID, limit: 256)
      let end = workout.endedAt ?? now ?? WorkoutClock.now
      guard allowActive || workout.status != .active,
        workout.status == .active ? workout.endedAt == nil : workout.endedAt != nil,
        workout.status == .active || workout.rest == nil,
        end >= workout.startedAt, workout.restSeconds > 0,
        canonicalDate(workout.dayKey), TrainingAnalytics.date(for: workout.dayKey) != nil,
        now.map({ workout.dayKey <= WorkoutClock.dayKey($0) }) ?? true,
        workout.status != .completed || !workout.exercises.isEmpty
      else { throw invalid }
      try WorkoutClock.validate(workout.startedAt)
      try WorkoutClock.validate(end)
      try workout.support?.validate(workout: workout)
      if let rest = workout.rest {
        guard workout.status == .active,
          workout.exercises.contains(where: { $0.id == rest.exerciseID }),
          rest.status == .running || rest.status == .paused,
          rest.status == .running
            ? (rest.deadline != nil && rest.remainingMS == nil)
            : (rest.deadline == nil && (rest.remainingMS ?? 0) > 0)
        else { throw invalid }
        if let deadline = rest.deadline { try WorkoutClock.validate(deadline) }
      }
      try unique(workout.exercises.compactMap(\.assignmentID))
      for exercise in workout.exercises {
        try definition(exercise.definition)
        guard exercise.definition.isEnabled,
          exercise.feelingTenths.map({ WorkoutRIR.isValidEffort($0) }) ?? true,
          workout.status != .completed || !exercise.sets.isEmpty
        else { throw invalid }
        if workout.status == .completed {
          guard exercise.setStartedAt == nil, exercise.setWeightGrams == nil,
            exercise.setEndedAt == nil, exercise.setComponents == nil
          else { throw invalid }
        }
        if let start = exercise.setStartedAt { try WorkoutClock.validate(start) }
        if let end = exercise.setEndedAt {
          try WorkoutClock.validate(end)
          guard let start = exercise.setStartedAt, end > start else { throw invalid }
        }
        if let grams = exercise.setWeightGrams {
          try components(exercise.setComponents, grams: grams)
        } else if exercise.setComponents != nil {
          throw invalid
        }
        if let goal = exercise.goal {
          try self.goal(goal)
          guard goal.definition.id == exercise.definition.id else { throw invalid }
        }
        for (index, set) in exercise.sets.enumerated() {
          guard set.number == index + 1, (set.bodyWeightLoadGrams ?? 0) >= 0,
            set.totalWeightGrams != nil,
            exercise.definition.tracking == .repetitions
              ? (set.repetitions ?? 0) > 0 && set.durationMS == nil
              : (set.durationMS ?? 0) > 0 && set.repetitions == nil
          else { throw invalid }
          try WorkoutClock.validate(set.completedAt)
          try components(set.components, grams: set.weightGrams)
        }
      }
    }
  }
  static func validate(_ data: TrainingDataSet) throws {
    guard data.bodyWeights.count <= 100000 else { throw invalid }
    try unique(data.bodyWeights.map(\.id))
    try unique(data.bodyWeights.map(\.dayKey))
    for weight in data.bodyWeights {
      _ = try weight.validated(now: WorkoutClock.now)
    }
    let c = data.configuration
    if let plan = c.attendancePlan {
      guard !plan.isEmpty,
        plan.allSatisfy({ day, mask in
          day.utf8.count == 10
            && day.range(of: "^[0-9]{4}-[0-9]{2}-[0-9]{2}$", options: .regularExpression) != nil
            && TrainingAnalytics.date(for: day) != nil && (0...127).contains(mask)
        })
      else { throw invalid }
    }
    guard c.exercises.count <= 1000, c.archivedExercises.count <= 1000, c.weightItems.count <= 1000,
      c.schedules.count <= 7,
      c.restSeconds > 0, (1...1000).contains(c.maximumWeightObjects), c.backpackWeightGrams >= 0
    else { throw invalid }
    try unique((c.exercises + c.archivedExercises).map(\.id))
    try unique(c.weightItems.map(\.id))
    try unique(c.schedules.map(\.id))
    try unique(c.goals.map { $0.definition.id })
    guard c.variants.count <= 10000, c.variantGoals.count <= 100000,
      c.identityAliases.count <= 10000
    else { throw invalid }
    try unique(c.variants.map(\.id))
    try unique(c.identityAliases.map(\.sourceID))
    try unique(c.completedExerciseMerges)
    for variant in c.variants { guard try variant.validated() == variant else { throw invalid } }
    var goalKeys = Set<String>()
    for item in c.variantGoals {
      guard
        c.variants.contains(where: {
          $0.id == item.variantID && $0.exerciseID == item.goal.definition.id
        }),
        item.goal.definition.variantID == item.variantID,
        item.scheduleID.isEmpty || c.schedules.contains(where: { $0.id == item.scheduleID }),
        goalKeys.insert(item.variantID + "\0" + item.scheduleID).inserted
      else { throw invalid }
      try goal(item.goal)
    }
    for alias in c.identityAliases {
      try text(alias.sourceID, limit: 256)
      guard
        c.variants.contains(where: { $0.id == alias.variantID && $0.exerciseID == alias.exerciseID }
        )
      else { throw invalid }
    }
    for ex in c.exercises + c.archivedExercises { try definition(ex) }
    for item in c.weightItems {
      try text(item.name)
      guard item.grams > 0, (1...1000).contains(item.quantity),
        item.id != WeightInventory.bag.id, item.id != WeightInventory.barID
      else { throw invalid }
    }
    if let handle = c.handleWeightGrams {
      guard handle > 0, handle <= Int.max / 2 else { throw invalid }
    } else if (c.exercises + c.archivedExercises).contains(where: { $0.dumbbellMode != nil }) {
      throw invalid
    }
    if let maximum = c.maximumPlatesPerEnd, !(1...1000).contains(maximum) { throw invalid }
    let bagLoads = try WeightInventory.loads(
      items: c.weightItems, maximumObjects: c.maximumWeightObjects,
      backpackGrams: c.backpackWeightGrams)
    if let grams = c.barWeightGrams {
      guard grams > 0, let highest = bagLoads.last?.grams, grams <= Int.max - highest
      else { throw invalid }
    } else if (c.exercises + c.archivedExercises).contains(where: { $0.barEnabled == true }) {
      throw invalid
    }
    guard Set(c.schedules.map(\.weekday)).count == c.schedules.count else { throw invalid }
    for schedule in c.schedules {
      try text(schedule.name)
      try unique(schedule.exerciseIDs)
      guard
        (schedule.assignmentExerciseIDs ?? [:]).allSatisfy({ id, exerciseID in
          schedule.exerciseIDs.contains(id) && id != exerciseID
        }), Set(schedule.setCounts.keys) == Set(schedule.exerciseIDs),
        schedule.setCounts.values.allSatisfy({ (1...1000).contains($0) }),
        Set(schedule.goals.keys).isSubset(of: Set(schedule.exerciseIDs))
      else { throw invalid }
      for (id, variantID) in schedule.variantIDs {
        guard schedule.exerciseIDs.contains(id),
          c.variants.contains(where: {
            $0.id == variantID
              && $0.exerciseID
                == c.definition(exerciseID: schedule.exerciseID(for: id))?.parentExerciseID
          })
        else { throw invalid }
      }
      guard Set(schedule.baseGoals.keys).isSubset(of: Set(schedule.exerciseIDs)) else {
        throw invalid
      }
      for (id, goal) in schedule.baseGoals {
        try self.goal(goal)
        let exerciseID = schedule.exerciseID(for: id)
        guard goal.definition.id == exerciseID,
          goal.definition.variantID == ExerciseVariant.baseID(for: exerciseID)
        else { throw invalid }
      }
      for (id, goal) in schedule.goals {
        try self.goal(goal)
        guard goal.definition.id == schedule.exerciseID(for: id) else {
          throw invalid
        }
      }
      guard (1...7).contains(schedule.weekday),
        schedule.reminderMinutes.map({ (0..<1440).contains($0) }) ?? true,
        schedule.exerciseIDs.allSatisfy({ id in
          c.definition(exerciseID: schedule.exerciseID(for: id)) != nil
        }),
        !schedule.isEnabled || !c.exercises(for: schedule).isEmpty
      else { throw invalid }
    }
    for goal in c.goals {
      try self.goal(goal)
      guard c.exercises.contains(where: { $0.id == goal.definition.id }) else { throw invalid }
    }
    _ = try data.notifications.validated()
    try workouts(data.workouts, allowActive: true)
  }
}
