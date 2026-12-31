import Foundation

public enum TrackingMode: String, CaseIterable, Codable, Sendable {
  case repetitions
  case duration
}

public struct TrainingExercise: Identifiable, Codable, Equatable, Sendable {
  public var id: String
  public var name: String
  public var tracking: TrackingMode
  public var setCount: Int
  public var minimumReps: Int?
  public var maximumReps: Int?
  public var durationSeconds: Int?
  public var isEnabled: Bool
  public var variant: ExerciseVariant? = nil
  public var bodyWeightPercentage: Int? = nil
  public var restOverride: Int? = nil
  public var barEnabled: Bool? = nil
  public var dumbbellMode: DumbbellMode? = nil

  func hasSameEquipment(as other: TrainingExercise) -> Bool {
    dumbbellMode == other.dumbbellMode && (barEnabled == true) == (other.barEnabled == true)
  }

  public init(
    id: String, name: String, tracking: TrackingMode, setCount: Int,
    minimumReps: Int?, maximumReps: Int?, durationSeconds: Int?, isEnabled: Bool,
    bodyWeightPercentage: Int? = nil, barEnabled: Bool? = nil, restOverride: Int? = nil,
    dumbbellMode: DumbbellMode? = nil
  ) {
    self.id = id
    self.name = name
    self.tracking = tracking
    self.setCount = setCount
    self.minimumReps = minimumReps
    self.maximumReps = maximumReps
    self.durationSeconds = durationSeconds
    self.isEnabled = isEnabled
    self.bodyWeightPercentage = bodyWeightPercentage
    self.barEnabled = barEnabled
    self.dumbbellMode = dumbbellMode
    self.restOverride = restOverride
  }

  public func validated() throws -> Self {
    var result = self
    result.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !id.isEmpty, !result.name.isEmpty else {
      throw TrainingError.invalid("Enter an exercise name.")
    }
    try TrainingText.validate(name: result.name, id: id)
    guard (0...100).contains(bodyWeightPercentage ?? 0) else {
      throw TrainingError.invalid("Enter a body weight percentage from 0 to 100.")
    }
    if let restOverride, !(1...3599).contains(restOverride) {
      throw TrainingError.invalid("Choose a rest between 1 second and 59 minutes 59 seconds.")
    }
    guard dumbbellMode == nil || barEnabled != true else {
      throw TrainingError.invalid("Choose either dumbbells or the bar.")
    }
    guard setCount > 0 else { throw TrainingError.invalid("Choose at least one set.") }
    switch tracking {
    case .repetitions:
      guard let minimumReps, let maximumReps, minimumReps > 0, maximumReps >= minimumReps else {
        throw TrainingError.invalid(
          "The maximum must be at least the minimum, with at least one repetition.")
      }
      result.durationSeconds = nil
    case .duration:
      if let durationSeconds, durationSeconds <= 0 {
        throw TrainingError.invalid("Enter a positive duration, or leave it blank.")
      }
      result.minimumReps = nil
      result.maximumReps = nil
    }
    return result
  }
}

public struct TrainingSchedule: Codable, Identifiable, Equatable, Sendable {
  public var id: String
  public var name: String
  public var weekday: Int
  public var isEnabled: Bool
  public var reminderMinutes: Int?
  public var exerciseIDs: [String]
  // Legacy assignments use the catalogue ID as their key. Repeated rows have their own key.
  public var assignmentExerciseIDs: [String: String]? = nil
  public var setCounts: [String: Int]
  public var goals: [String: ExerciseGoal]
  public var variantIDs: [String: String] = [:]
  public var baseGoals: [String: ExerciseGoal] = [:]
  public var skills: [SkillAssignment] = []
  public var skillPlacement: SkillPlacement = .beforeForce

  public init(
    id: String, name: String, weekday: Int, isEnabled: Bool,
    reminderMinutes: Int?, exerciseIDs: [String], setCounts: [String: Int] = [:],
    goals: [String: ExerciseGoal] = [:], skills: [SkillAssignment] = [],
    skillPlacement: SkillPlacement = .beforeForce
  ) {
    self.id = id
    self.name = name
    self.weekday = weekday
    self.isEnabled = isEnabled
    self.reminderMinutes = reminderMinutes
    self.exerciseIDs = exerciseIDs
    self.setCounts = setCounts
    self.goals = goals
    self.skills = skills
    self.skillPlacement = skillPlacement
  }

  public func exerciseID(for assignmentID: String) -> String {
    assignmentExerciseIDs?[assignmentID] ?? assignmentID
  }

  public func containsExercise(_ id: String) -> Bool {
    exerciseIDs.contains { exerciseID(for: $0) == id }
  }

  public mutating func addExercise(_ id: String) {
    let assignmentID = UUID().uuidString
    if assignmentExerciseIDs == nil { assignmentExerciseIDs = [:] }
    assignmentExerciseIDs?[assignmentID] = id
    exerciseIDs.append(assignmentID)
    setCounts[assignmentID] = 4
  }

  public mutating func removeAssignment(_ id: String) {
    exerciseIDs.removeAll { $0 == id }
    assignmentExerciseIDs?.removeValue(forKey: id)
    if assignmentExerciseIDs?.isEmpty == true { assignmentExerciseIDs = nil }
    setCounts.removeValue(forKey: id)
    variantIDs.removeValue(forKey: id)
    goals.removeValue(forKey: id)
    baseGoals.removeValue(forKey: id)
  }

  enum CodingKeys: String, CodingKey {
    case id, name, weekday, isEnabled, reminderMinutes, exerciseIDs, setCounts, goals, variantIDs,
      baseGoals, assignmentExerciseIDs,
      skills,
      skillPlacement
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    id = try c.decode(String.self, forKey: .id)
    name = try c.decode(String.self, forKey: .name)
    weekday = try c.decode(Int.self, forKey: .weekday)
    isEnabled = try c.decode(Bool.self, forKey: .isEnabled)
    reminderMinutes = try c.decodeIfPresent(Int.self, forKey: .reminderMinutes)
    exerciseIDs = try c.decode([String].self, forKey: .exerciseIDs)
    assignmentExerciseIDs = try c.decodeIfPresent(
      [String: String].self, forKey: .assignmentExerciseIDs)
    setCounts = try c.decodeIfPresent([String: Int].self, forKey: .setCounts) ?? [:]
    goals = try c.decodeIfPresent([String: ExerciseGoal].self, forKey: .goals) ?? [:]
    variantIDs = try c.decodeIfPresent([String: String].self, forKey: .variantIDs) ?? [:]
    baseGoals =
      try c.decodeIfPresent([String: ExerciseGoal].self, forKey: .baseGoals)
      ?? goals.filter {
        $0.value.definition.variantID == ExerciseVariant.baseID(for: $0.value.definition.id)
      }
    skills = try c.decodeIfPresent([SkillAssignment].self, forKey: .skills) ?? []
    skillPlacement =
      try c.decodeIfPresent(SkillPlacement.self, forKey: .skillPlacement) ?? .beforeForce
  }

}

public struct TrainingSnapshot: Codable, Equatable, Sendable {
  public var exercises: [TrainingExercise]
  public var variants: [ExerciseVariant] = []
  public var variantGoals: [VariantGoal] = []
  public var identityAliases: [ExerciseIdentityAlias] = []
  public var completedExerciseMerges: [String] = []
  public var archivedExercises: [TrainingExercise] = []
  public var attendancePlan: [String: Int]?
  public var schedules: [TrainingSchedule]
  public var restSeconds: Int
  public var weightItems: [WeightItem] = []
  public var goals: [ExerciseGoal] = []
  public var stretchingEnabled: Bool = true
  public var maximumWeightObjects: Int = 10
  public var backpackWeightGrams: Int = 3000
  public var barWeightGrams: Int?
  public var handleWeightGrams: Int?
  public var maximumPlatesPerEnd: Int?
  public var skills: [SkillDefinition] = []
  public var skillProgress: [SkillProgress] = []

  public init(
    exercises: [TrainingExercise], schedules: [TrainingSchedule], restSeconds: Int,
    weightItems: [WeightItem] = [], goals: [ExerciseGoal] = [], stretchingEnabled: Bool = true,
    skills: [SkillDefinition] = [], skillProgress: [SkillProgress] = [],
    maximumWeightObjects: Int = 10, backpackWeightGrams: Int = 3000,
    archivedExercises: [TrainingExercise] = [], barWeightGrams: Int? = nil
  ) {
    self.exercises = exercises
    self.archivedExercises = archivedExercises
    self.schedules = schedules
    self.restSeconds = restSeconds
    self.weightItems = weightItems
    self.goals = goals
    self.stretchingEnabled = stretchingEnabled
    self.maximumWeightObjects = maximumWeightObjects
    self.backpackWeightGrams = backpackWeightGrams
    self.barWeightGrams = barWeightGrams
    self.skills = skills
    self.skillProgress = skillProgress
  }

  enum CodingKeys: String, CodingKey {
    case exercises, archivedExercises, variants, variantGoals, identityAliases,
      completedExerciseMerges, attendancePlan, schedules, restSeconds, weightItems, goals,
      stretchingEnabled, skills,
      skillProgress, maximumWeightObjects, backpackWeightGrams, barWeightGrams,
      handleWeightGrams, maximumPlatesPerEnd
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    exercises = try c.decode([TrainingExercise].self, forKey: .exercises)
    variants = try c.decodeIfPresent([ExerciseVariant].self, forKey: .variants) ?? []
    variantGoals = try c.decodeIfPresent([VariantGoal].self, forKey: .variantGoals) ?? []
    identityAliases =
      try c.decodeIfPresent([ExerciseIdentityAlias].self, forKey: .identityAliases) ?? []
    completedExerciseMerges =
      try c.decodeIfPresent([String].self, forKey: .completedExerciseMerges) ?? []
    archivedExercises =
      try c.decodeIfPresent([TrainingExercise].self, forKey: .archivedExercises) ?? []
    attendancePlan = try c.decodeIfPresent([String: Int].self, forKey: .attendancePlan)
    schedules = try c.decode([TrainingSchedule].self, forKey: .schedules)
    restSeconds = try c.decode(Int.self, forKey: .restSeconds)
    weightItems = try c.decode([WeightItem].self, forKey: .weightItems)
    goals = try c.decode([ExerciseGoal].self, forKey: .goals)
    stretchingEnabled = try c.decodeIfPresent(Bool.self, forKey: .stretchingEnabled) ?? true
    maximumWeightObjects =
      c.contains(.maximumWeightObjects)
      ? try c.decode(Int.self, forKey: .maximumWeightObjects) : 10
    backpackWeightGrams =
      c.contains(.backpackWeightGrams)
      ? try c.decode(Int.self, forKey: .backpackWeightGrams) : 3000
    barWeightGrams = try c.decodeIfPresent(Int.self, forKey: .barWeightGrams)
    handleWeightGrams = try c.decodeIfPresent(Int.self, forKey: .handleWeightGrams)
    maximumPlatesPerEnd = try c.decodeIfPresent(Int.self, forKey: .maximumPlatesPerEnd)
    skills =
      try c.decodeIfPresent([SkillDefinition].self, forKey: .skills) ?? SkillCatalogue.definitions
    skillProgress = try c.decodeIfPresent([SkillProgress].self, forKey: .skillProgress) ?? []
  }

  public func equipmentLoad(_ load: AvailableLoad, for exercise: TrainingExercise) -> AvailableLoad
  {
    if exercise.dumbbellMode != nil, load.matchesEquipment(of: exercise) { return load }
    if !load.matchesEquipment(of: exercise) {
      let bagLoads =
        (try? WeightInventory.loads(
          items: weightItems, maximumObjects: maximumWeightObjects,
          backpackGrams: backpackWeightGrams)) ?? []
      return AvailableLoad.reference(load.grams, in: loads(bagLoads, for: exercise)) ?? load
    }
    let oldBar = load.components.first { $0.id == WeightInventory.barID }
    let base = AvailableLoad(
      grams: load.grams - (oldBar?.grams ?? 0),
      components: load.components.filter { $0.id != WeightInventory.barID })
    guard exercise.barEnabled == true, let barWeightGrams else { return base }
    return WeightInventory.barLoads(from: [base], barGrams: barWeightGrams).first ?? load
  }

  public func loads(_ bagLoads: [AvailableLoad], for exercise: TrainingExercise) -> [AvailableLoad]
  {
    if let mode = exercise.dumbbellMode {
      return DumbbellLoads.calculate(
        items: weightItems, handleGrams: handleWeightGrams ?? 0, mode: mode,
        maximumPlates: maximumPlatesPerEnd)
    }
    guard exercise.barEnabled == true, let barWeightGrams else { return bagLoads }
    return WeightInventory.barLoads(from: bagLoads, barGrams: barWeightGrams)
  }

  public func isAvailable(_ load: AvailableLoad, for exercise: TrainingExercise) -> Bool {
    guard load.matchesEquipment(of: exercise) else { return false }
    if let mode = exercise.dumbbellMode {
      return DumbbellLoads.isAvailable(
        load, items: weightItems, handleGrams: handleWeightGrams ?? 0, mode: mode,
        maximumPlates: maximumPlatesPerEnd)
    }
    return WeightInventory.isAvailable(
      load, items: weightItems, maximumObjects: maximumWeightObjects,
      backpackGrams: backpackWeightGrams, barGrams: barWeightGrams)
  }

  public func plannedExercise(in schedule: TrainingSchedule, assignmentID: String)
    -> TrainingExercise?
  {
    guard
      var exercise = definition(
        exerciseID: schedule.exerciseID(for: assignmentID),
        variantID: schedule.variantIDs[assignmentID]
      )
    else { return nil }
    exercise.setCount = schedule.setCounts[assignmentID] ?? exercise.setCount
    return exercise
  }

  public func workoutAssignments(for schedule: TrainingSchedule) -> [ExerciseWorkoutTarget] {
    schedule.exerciseIDs.compactMap { id in
      guard let exercise = plannedExercise(in: schedule, assignmentID: id), exercise.isEnabled
      else { return nil }
      return ExerciseWorkoutTarget(
        schedule: schedule, assignmentID: id, exercise: exercise, goal: schedule.goals[id])
    }
  }

  public func exercises(for schedule: TrainingSchedule) -> [TrainingExercise] {
    workoutAssignments(for: schedule).map(\.exercise)
  }

  public func schedule(on date: Date, calendar: Calendar = .current) -> TrainingSchedule? {
    schedules.first {
      $0.isEnabled && $0.weekday == Self.isoWeekday(on: date, calendar: calendar)
        && !exercises(for: $0).isEmpty
    }
  }

  public func schedulesEmptied(removingExerciseID id: String) -> [TrainingSchedule] {
    schedules.filter {
      $0.isEnabled && $0.containsExercise(id)
        && exercises(for: $0).allSatisfy { $0.parentExerciseID == id }
    }
  }

  public static func isoWeekday(on date: Date, calendar: Calendar = .current) -> Int {
    (calendar.component(.weekday, from: date) + 5) % 7 + 1
  }
}

public enum TrainingError: Error, LocalizedError, Sendable {
  case invalid(String)
  case storage
  case newerSchema

  public var errorDescription: String? {
    switch self {
    case .invalid(let message): message
    case .storage:
      "Unable to access local data. Try again without deleting Reps."
    case .newerSchema:
      "These data require a newer version of Reps. They have been preserved."
    }
  }
}
