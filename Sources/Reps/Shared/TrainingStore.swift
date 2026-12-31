import Foundation
import RepsCore
import SportLiveSupport
import SwiftUI
import UIKit

@MainActor
final class TrainingStore: ObservableObject {
  enum Phase {
    case loading
    case ready(TrainingSnapshot)
    case failed(String)
  }

  @Published private(set) var phase: Phase = .loading
  @Published private(set) var availableLoads: [AvailableLoad] = [.bodyweight]
  @Published private(set) var historyRevision = 0
  @Published private(set) var notificationPreferences = NotificationPreferences()
  @Published private(set) var bodyWeights: [BodyWeightMeasurement] = []
  @Published private(set) var bodyWeightEntryRequest: UUID?
  @Published private(set) var skillHistory: [SkillPractice] = []
  var activeSkillPractice: SkillPractice? {
    skillHistory.first { $0.origin.workoutID == nil && !$0.state.isTerminal }
  }
  @Published private(set) var workouts: WorkoutOverview = .empty
  @Published private(set) var workoutError: String?
  @Published private(set) var liveActivityMessage: String?
  @Published private(set) var pendingWorkoutID: String?
  var isReady: Bool {
    if case .ready = phase { return true }
    return false
  }
  func isLoadAvailable(_ load: AvailableLoad, for exercise: TrainingExercise) -> Bool {
    guard case .ready(let snapshot) = phase else { return false }
    return snapshot.isAvailable(load, for: exercise)
  }

  func loadChoices(retaining selected: AvailableLoad, for exercise: TrainingExercise)
    -> [AvailableLoad]
  {
    guard case .ready(let snapshot) = phase else { return [] }
    if exercise.dumbbellMode != nil { return snapshot.loads([], for: exercise) }
    return WeightInventory.spacedLoads(
      snapshot.loads(availableLoads, for: exercise),
      retaining: selected.usesBar == (exercise.barEnabled == true) ? selected : nil,
      items: snapshot.weightItems,
      maximumObjects: snapshot.maximumWeightObjects, backpackGrams: snapshot.backpackWeightGrams,
      barGrams: snapshot.barWeightGrams)
  }

  func loads(for exercise: TrainingExercise) -> [AvailableLoad] {
    guard case .ready(let snapshot) = phase else { return availableLoads }
    return snapshot.loads(availableLoads, for: exercise)
  }

  private var refreshingWorkouts = false
  private var workoutRefreshPending = false
  private var pendingRestFeedback = false
  private var workoutFeedback = WorkoutFeedbackTracker()
  private lazy var restFeedback = RestFeedback()
  var repository: RepsRepository?
  private var loading = false
  private var generation = 0
  private var workoutGeneration = 0

  func reload() async {
    guard !loading else { return }
    loading = true
    defer { loading = false }
    generation += 1
    let request = generation
    do {
      if repository == nil {
        repository = try await RepsRuntime.shared.repository()
      }
      guard let repository else { throw TrainingError.storage }
      workoutGeneration += 1
      let workoutRequest = workoutGeneration
      let overview = try await repository.workoutOverview(now: WorkoutClock.now)
      let snapshot = try await repository.snapshot()
      let preferences = try await repository.reminderContext().preferences
      let weights = try await repository.bodyWeightMeasurements()
      let skills = try await repository.skillPractices()
      consumeFeedback(overview)
      if workoutGeneration == workoutRequest {
        workouts = overview
        workoutError = nil
      }
      if generation == request {
        availableLoads = try WeightInventory.loads(
          items: snapshot.weightItems, maximumObjects: snapshot.maximumWeightObjects,
          backpackGrams: snapshot.backpackWeightGrams)
        bodyWeights = weights
        skillHistory = skills
        phase = .ready(snapshot)
        notificationPreferences = preferences
        if !overview.expiredStretchIDs.isEmpty { historyRevision += 1 }
      }
      await refreshLiveActivity(retry: true)
      await LocalReminderCoordinator.shared.refresh()
    } catch {
      if generation == request { phase = .failed(error.localizedDescription) }
    }
  }

  func saveSchedule(_ schedule: TrainingSchedule, creating: Bool = false) async throws {
    try await commit { try await $0.saveSchedule(schedule, creating: creating) }
  }

  func deleteSchedule(id: String) async throws {
    try await commit { try await $0.deleteSchedule(id: id) }
  }

  func archiveExercise(id: String) async throws {
    try await commit { try await $0.archiveExercise(id: id) }
  }

  func deleteExercise(id: String) async throws {
    try await commit { try await $0.deleteExercise(id: id) }
  }
  func deleteArchivedExercise(id: String) async throws {
    try await commit { try await $0.deleteArchivedExercise(id: id) }
  }

  func saveExercise(
    _ exercise: TrainingExercise, newBarWeight: Int? = nil, repetitionRange: ClosedRange<Int>? = nil
  ) async throws {
    try await commit {
      try await $0.saveExercise(
        exercise, newBarWeight: newBarWeight, repetitionRange: repetitionRange)
    }
  }

  func reorderExercises(ids: [String]) async throws {
    try await commit { try await $0.reorderExercises(ids: ids) }
  }

  func saveRest(seconds: Int) async throws {
    try await commit { try await $0.saveRest(seconds: seconds) }
  }

  func saveBackpackWeight(grams: Int) async throws {
    try await commit { try await $0.saveBackpackWeight(grams: grams) }
  }

  func saveHandleWeight(grams: Int) async throws {
    try await commit { try await $0.saveHandleWeight(grams: grams) }
  }

  func saveMaximumPlatesPerEnd(_ maximum: Int?) async throws {
    try await commit { try await $0.saveMaximumPlatesPerEnd(maximum) }
  }

  func saveBarWeight(grams: Int) async throws {
    try await commit { try await $0.saveBarWeight(grams: grams) }
  }

  func saveMaximumWeightObjects(_ maximum: Int) async throws {
    try await commit { try await $0.saveMaximumWeightObjects(maximum) }
  }

  func saveStretching(enabled: Bool) async throws {
    try await commit { try await $0.saveStretching(enabled: enabled) }
  }

  func setWorkoutReminder(scheduleID: String, minutes: Int?) async throws {
    try await commit { try await $0.setWorkoutReminder(scheduleID: scheduleID, minutes: minutes) }
  }

  func saveNotificationPreferences(_ preferences: NotificationPreferences) async throws {
    try await commit { try await $0.saveNotificationPreferences(preferences) }
  }

  func saveBodyWeight(_ proposed: BodyWeightMeasurement, original: BodyWeightMeasurement?)
    async throws
  {
    try await commit {
      try await $0.saveBodyWeight(proposed, original: original, now: WorkoutClock.now)
    }
    await LocalReminderCoordinator.shared.clearBodyWeightReminder(dayKey: proposed.dayKey)
  }

  func deleteBodyWeight(_ original: BodyWeightMeasurement) async throws {
    try await commit { try await $0.deleteBodyWeight(original) }
  }

  func requestBodyWeightEntry() { bodyWeightEntryRequest = UUID() }
  func consumeBodyWeightEntryRequest() { bodyWeightEntryRequest = nil }

  func startWorkout(
    scheduleID: String, restartingWorkoutID: String? = nil,
    loadOverrides: [String: AvailableLoad] = [:],
    stretch: StretchMovement? = nil, stretchSeconds: Int = 30, warmUpSets: Int? = nil
  )
    async throws -> String
  {
    guard let repository else { throw TrainingError.storage }
    generation += 1
    workoutGeneration += 1
    let feedbackBaseline = workouts
    let session = try await repository.startWorkout(
      scheduleID: scheduleID, now: WorkoutClock.now, restartingWorkoutID: restartingWorkoutID,
      loadOverrides: loadOverrides,
      includeSupport: true, stretch: stretch, stretchSeconds: stretchSeconds, warmUpSets: warmUpSets
    )
    try await refreshState(repository, feedbackBaseline: feedbackBaseline)
    return session.id
  }

  func beginSet(
    workout: WorkoutSession, exercise: WorkoutExercise, weightGrams: Int? = nil,
    load: AvailableLoad? = nil
  ) async throws {
    try await commit {
      try await $0.beginSet(
        workoutID: workout.id, exerciseID: exercise.id, number: exercise.sets.count + 1,
        weightGrams: weightGrams, load: load, now: WorkoutClock.now)
    }
  }

  func finishTimedSet(workout: WorkoutSession, exercise: WorkoutExercise) async throws {
    try await commit {
      try await $0.finishTimedSet(
        workoutID: workout.id, exerciseID: exercise.id, number: exercise.sets.count + 1,
        now: WorkoutClock.now)
    }
  }

  func cancelSetCountdown(workout: WorkoutSession, exercise: WorkoutExercise) async throws {
    guard let start = exercise.setStartedAt else { return }
    try await commit {
      try await $0.cancelSetCountdown(
        workoutID: workout.id, exerciseID: exercise.id, number: exercise.sets.count + 1,
        expectedStart: start, now: WorkoutClock.now)
    }
  }

  func recordSet(
    workout: WorkoutSession, exercise: WorkoutExercise, repetitions: Int?, weightGrams: Int,
    load: AvailableLoad? = nil
  ) async throws {
    try await commit {
      try await $0.recordSet(
        workoutID: workout.id, exerciseID: exercise.id, number: exercise.sets.count + 1,
        repetitions: repetitions, weightGrams: weightGrams, load: load,
        directVariantID: workout.phase == .readySet ? exercise.definition.variantID : nil,
        now: WorkoutClock.now)
    }
  }

  func saveFeeling(workout: WorkoutSession, exercise: WorkoutExercise, tenths: Int) async throws {
    try await commit {
      try await $0.saveFeeling(
        workoutID: workout.id, exerciseID: exercise.id, tenths: tenths, now: WorkoutClock.now)
    }
  }

  func beginSupport(workout: WorkoutSession, step: WorkoutSupportStep) async throws {
    try await commit {
      try await $0.beginSupport(workoutID: workout.id, stepID: step.id, now: WorkoutClock.now)
    }
  }
  func finishSupport(workout: WorkoutSession, step: WorkoutSupportStep, repetitions: Int?)
    async throws
  {
    try await commit {
      try await $0.finishSupport(
        workoutID: workout.id, stepID: step.id, repetitions: repetitions, now: WorkoutClock.now)
    }
  }
  func cancelSupportCountdown(workout: WorkoutSession, step: WorkoutSupportStep) async throws {
    guard let start = step.startedAt else { return }
    try await commit {
      try await $0.cancelSupportCountdown(
        workoutID: workout.id, stepID: step.id, expectedStart: start, now: WorkoutClock.now)
    }
  }

  func changeRest(id: String, action: RestAction) async throws {
    try await commit { try await $0.changeRest(id: id, action: action, now: WorkoutClock.now) }
  }

  func cancelWorkout(id: String) async throws {
    try await commit { try await $0.cancelWorkout(id: id, now: WorkoutClock.now) }
  }

  func addHistoricalWorkout(_ draft: ManualWorkout) async throws {
    try await commit { try await $0.addHistoricalWorkout(draft, now: WorkoutClock.now) }
  }

  func saveWeightItem(_ item: WeightItem) async throws {
    try await commit { try await $0.saveWeightItem(item) }
  }
  func deleteWeightItem(id: String) async throws {
    try await commit { try await $0.deleteWeightItem(id: id) }
  }
  func updateHistoricalWorkout(_ draft: ManualWorkout, original: WorkoutSession) async throws {
    try await commit {
      try await $0.updateHistoricalWorkout(draft, original: original, now: WorkoutClock.now)
    }
  }
  func historyExercises() async throws -> [TrainingExercise] {
    guard let repository else { throw TrainingError.storage }
    return try await repository.historyExercises()
  }
  func exerciseHistory(exerciseID: String, variantID: String? = nil) async throws
    -> [ExercisePerformance]
  {
    guard let repository else { throw TrainingError.storage }
    return try await repository.exerciseHistory(exerciseID: exerciseID, variantID: variantID)
  }

  func deleteHistoricalWorkout(id: String) async throws {
    try await commit { try await $0.deleteHistoricalWorkout(id: id) }
  }

  func workout(id: String) async throws -> WorkoutSession {
    guard let repository else { throw TrainingError.storage }
    return try await repository.workout(id: id)
  }

  func previousPerformance(
    exerciseID: String, excludingWorkoutID: String, variantID: String? = nil,
    assignmentID: String? = nil
  )
    async throws
    -> WorkoutExercise?
  {
    guard let repository else { throw TrainingError.storage }
    return try await repository.previousPerformance(
      exerciseID: exerciseID, excludingWorkoutID: excludingWorkoutID, variantID: variantID,
      assignmentID: assignmentID)
  }

  func goalContext(
    exerciseID: String, scheduleID: String? = nil, variantID: String? = nil,
    assignmentID: String? = nil
  )
    async throws -> GoalContext
  {
    guard let repository else { throw TrainingError.storage }
    return try await repository.goalContext(
      exerciseID: exerciseID, scheduleID: scheduleID, variantID: variantID,
      assignmentID: assignmentID)
  }
  func saveGoal(
    _ goal: ExerciseGoal, original: ExerciseGoal?, scheduleID: String? = nil,
    assignmentID: String? = nil
  )
    async throws
  {
    try await commit {
      try await $0.saveGoal(
        goal, original: original, scheduleID: scheduleID, assignmentID: assignmentID)
    }
  }
  func saveTimedGoal(
    _ goal: ExerciseGoal, original: ExerciseGoal?, originalExercise: TrainingExercise,
    scheduleID: String? = nil, assignmentID: String? = nil
  ) async throws {
    try await commit {
      try await $0.saveTimedGoal(
        goal, original: original, originalExercise: originalExercise, scheduleID: scheduleID,
        assignmentID: assignmentID)
    }
  }
  func adoptGoal(
    _ suggestion: GoalSuggestion, original: ExerciseGoal?, scheduleID: String? = nil,
    assignmentID: String? = nil
  )
    async throws
  {
    try await commit {
      try await $0.adoptGoal(
        suggestion, original: original, scheduleID: scheduleID, assignmentID: assignmentID)
    }
  }
  func exerciseLoadGoalDecision(workout: WorkoutSession, exercise: WorkoutExercise, tenths: Int)
    async throws -> ExerciseLoadGoalDecision?
  {
    guard let repository else { throw TrainingError.storage }
    return try await repository.exerciseLoadGoalDecision(
      workoutID: workout.id, exerciseID: exercise.id,
      feelingTenths: tenths, now: WorkoutClock.now)
  }
  func resolveExerciseLoadGoal(_ decision: ExerciseLoadGoalDecision, update: Bool) async throws {
    try await commit {
      try await $0.resolveExerciseLoadGoal(decision, update: update, now: WorkoutClock.now)
    }
  }
  func correctSet(
    workoutID: String, exerciseID: String, original: WorkoutSet, repetitions: Int?,
    durationMS: Int?, weightGrams: Int, load: AvailableLoad?
  ) async throws {
    try await commit {
      try await $0.correctSet(
        workoutID: workoutID, exerciseID: exerciseID, original: original, repetitions: repetitions,
        durationMS: durationMS, weightGrams: weightGrams, load: load)
    }
  }
  func progressReports(workoutID: String) async throws -> [ExerciseReport] {
    guard let repository else { throw TrainingError.storage }
    return try await repository.progressReports(workoutID: workoutID)
  }

  func exportTraining() async throws -> TrainingArchive {
    guard let repository else { throw TrainingError.storage }
    return try await repository.exportTraining(now: WorkoutClock.now)
  }
  func recoveryArchive() async throws -> TrainingArchive? {
    guard let repository else { throw TrainingError.storage }
    return try await repository.recoveryArchive()
  }
  func previewCSVImport(_ records: [WorkoutSession]) async throws -> TrainingImportPreview {
    guard let repository else { throw TrainingError.storage }
    return try await repository.previewCSVImport(records, now: WorkoutClock.now)
  }
  func previewArchiveImport(_ archive: TrainingArchive) async throws -> TrainingImportPreview {
    guard let repository else { throw TrainingError.storage }
    return try await repository.previewArchiveImport(archive, now: WorkoutClock.now)
  }
  func applyTrainingImport(_ preview: TrainingImportPreview) async throws {
    try await commit { try await $0.applyTrainingImport(preview, now: WorkoutClock.now) }
  }

  func refreshWorkouts() async {
    guard let repository else { return }
    workoutRefreshPending = true
    guard !refreshingWorkouts else { return }
    refreshingWorkouts = true
    defer { refreshingWorkouts = false }
    repeat {
      workoutRefreshPending = false
      workoutGeneration += 1
      let request = workoutGeneration
      let configurationRequest = generation
      do {
        let overview = try await repository.workoutOverview(now: WorkoutClock.now)
        let skills = try await repository.skillPractices()
        consumeFeedback(overview)
        if !overview.expiredStretchIDs.isEmpty {
          let snapshot = try await repository.snapshot()
          if generation == configurationRequest && workoutGeneration == request {
            availableLoads = try WeightInventory.loads(
              items: snapshot.weightItems, maximumObjects: snapshot.maximumWeightObjects,
              backpackGrams: snapshot.backpackWeightGrams)
            phase = .ready(snapshot)
            historyRevision += 1
          }
        }
        if workoutGeneration == request {
          workouts = overview
          skillHistory = skills
          workoutError = nil
        }
        await refreshLiveActivity()
      } catch {
        if workoutGeneration == request { workoutError = error.localizedDescription }
      }
    } while workoutRefreshPending
  }

  private func refreshState(_ repository: RepsRepository, feedbackBaseline: WorkoutOverview)
    async throws
  {
    generation += 1
    let request = generation
    workoutGeneration += 1
    let workoutRequest = workoutGeneration
    let overview = try await repository.workoutOverview(now: WorkoutClock.now)
    let snapshot = try await repository.snapshot()
    let preferences = try await repository.reminderContext().preferences
    let weights = try await repository.bodyWeightMeasurements()
    let skills = try await repository.skillPractices()
    consumeFeedback(overview)
    var event = workoutFeedback.event(from: feedbackBaseline, to: overview)
    if workoutGeneration == workoutRequest {
      workouts = overview
      workoutError = nil
    }
    if generation == request {
      if case .ready(let previous) = phase,
        previous.goals != snapshot.goals
          || previous.schedules.map(\.goals) != snapshot.schedules.map(\.goals)
      {
        event = .success
      }
      availableLoads = try WeightInventory.loads(
        items: snapshot.weightItems, maximumObjects: snapshot.maximumWeightObjects,
        backpackGrams: snapshot.backpackWeightGrams)
      bodyWeights = weights
      skillHistory = skills
      phase = .ready(snapshot)
      notificationPreferences = preferences
      historyRevision += 1
    }
    // Do not wait for ActivityKit or notification reconciliation to acknowledge saved state.
    if let event, overview.expiredRestIDs.isEmpty && overview.expiredStretchIDs.isEmpty {
      RepsHaptics.shared.play(event)
    }
    await refreshLiveActivity()
    await LocalReminderCoordinator.shared.refresh()
  }

  func refreshLiveActivity(retry: Bool = false) async {
    await RestActivityCoordinator.shared.refresh(retry: retry)
    liveActivityMessage = RestActivityCoordinator.shared.message
  }

  func requestWorkoutLink(_ url: URL) {
    guard ["reps", "sport"].contains(url.scheme ?? ""), url.host == "workout",
      UUID(uuidString: url.lastPathComponent) != nil
    else { return }
    pendingWorkoutID = url.lastPathComponent
  }

  func consumeWorkoutLink() { pendingWorkoutID = nil }

  private func consumeFeedback(_ overview: WorkoutOverview) {
    pendingRestFeedback =
      pendingRestFeedback || !overview.expiredRestIDs.isEmpty || !overview.expiredStretchIDs.isEmpty
    if pendingRestFeedback && UIApplication.shared.applicationState == .active {
      pendingRestFeedback = false
      restFeedback.play()
    }
  }

  func commit(_ operation: (RepsRepository) async throws -> Void) async throws {
    guard let repository else { throw TrainingError.storage }
    generation += 1
    workoutGeneration += 1
    let feedbackBaseline = workouts
    try await operation(repository)
    try await refreshState(repository, feedbackBaseline: feedbackBaseline)
  }
}

struct TrainingContent<Content: View>: View {
  @EnvironmentObject private var store: TrainingStore
  @ViewBuilder var content: (TrainingSnapshot) -> Content

  var body: some View {
    switch store.phase {
    case .loading:
      ProgressView("Loading…")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    case .ready(let snapshot):
      content(snapshot)
    case .failed(let message):
      ContentUnavailableView {
        Label("Data Unavailable", systemImage: "exclamationmark.triangle")
      } description: {
        Text(message)
      } actions: {
        Button("Try Again") { Task { await store.reload() } }
      }
    }
  }
}

extension TrainingStore {
  func saveVariant(_ variant: ExerciseVariant) async throws {
    try await commit { try await $0.saveVariant(variant) }
  }
  func archiveVariant(id: String) async throws {
    try await commit { try await $0.archiveVariant(id: id) }
  }
  func selectWorkoutVariant(workoutID: String, exerciseID: String, variantID: String) async throws {
    try await commit {
      try await $0.selectWorkoutVariant(
        workoutID: workoutID, exerciseID: exerciseID, variantID: variantID)
    }
  }
}

extension TrainingStore {
  func setScheduleVariant(scheduleID: String, exerciseID: String, variantID: String) async throws {
    try await commit {
      try await $0.setScheduleVariant(
        scheduleID: scheduleID, exerciseID: exerciseID, variantID: variantID)
    }
  }
}
