import Foundation
import XCTest

@testable import RepsCore

final class DumbbellLoadTests: XCTestCase {
  private let plates = [
    WeightItem(id: "large", name: "2 kg", grams: 2000, isEnabled: true, quantity: 2, isPlate: true),
    WeightItem(id: "small", name: "1 kg", grams: 1000, isEnabled: true, quantity: 4, isPlate: true),
    WeightItem(id: "book", name: "Book", grams: 1000, isEnabled: true, quantity: 20),
    WeightItem(
      id: "disabled", name: "Disabled", grams: 1500, isEnabled: false, quantity: 4, isPlate: true),
  ]

  func testMixedPlatesRespectStockAndEachEndLimit() throws {
    let pair = DumbbellLoads.calculate(
      items: plates, handleGrams: 2000, mode: .pair, maximumPlates: nil)
    XCTAssertEqual(pair.map(\.grams), [4000, 8000, 12000])
    let mixed = try XCTUnwrap(pair.last)
    XCTAssertEqual(mixed.displayedGrams, 6000)
    for end in 1...4 {
      XCTAssertEqual(
        mixed.components.filter { DumbbellLoads.endNumber(for: $0) == end }.map(\.grams).reduce(
          0, +),
        2000)
    }
    let limited = DumbbellLoads.calculate(
      items: plates, handleGrams: 2000, mode: .pair, maximumPlates: 1)
    XCTAssertEqual(limited.map(\.grams), [4000, 8000])
    let single = DumbbellLoads.calculate(
      items: plates, handleGrams: 2000, mode: .single, maximumPlates: 1)
    XCTAssertEqual(single.map(\.grams), [2000, 4000, 6000])
    let bag = try WeightInventory.loads(items: plates, maximumObjects: 2)
    XCTAssertTrue(bag.contains { $0.components.contains { $0.id == "large" } })
  }

  func testPlateLayoutsDistinguishEqualMassFromIdenticalPlates() throws {
    let pair = DumbbellLoads.calculate(
      items: plates, handleGrams: 2000, mode: .pair, maximumPlates: nil)
    XCTAssertEqual(
      DumbbellLoads.plateCountsByEnd(for: try XCTUnwrap(pair.first)), [[:], [:], [:], [:]])
    let symmetric = try XCTUnwrap(pair.first { $0.grams == 8000 })
    XCTAssertEqual(
      DumbbellLoads.plateCountsByEnd(for: symmetric), Array(repeating: [1000: 1], count: 4))
    let mixed = DumbbellLoads.plateCountsByEnd(for: try XCTUnwrap(pair.last))
    XCTAssertEqual(mixed.filter { $0 == [2000: 1] }.count, 2)
    XCTAssertEqual(mixed.filter { $0 == [1000: 2] }.count, 2)

    let split = AvailableLoad(
      grams: 7000,
      components: [
        .init(id: DumbbellLoads.handleID, name: "Handle", grams: 2000),
        .init(id: "dumbbell-end-1:a", name: "A", grams: 1250),
        .init(id: "dumbbell-end-1:b", name: "B", grams: 1250),
        .init(id: "dumbbell-end-2:a", name: "A", grams: 2500, quantity: 2),
      ])
    XCTAssertEqual(DumbbellLoads.plateCountsByEnd(for: split), [[1250: 2], [1250: 2]])
  }

  func testEqualTotalPreservesGoalAcrossEquipment() throws {
    let base = TrainingExercise(
      id: "row", name: "Row", tracking: .repetitions, setCount: 1,
      minimumReps: 8, maximumReps: 12, durationSeconds: nil, isEnabled: true)
    var target = base
    target.dumbbellMode = .pair
    let previous = WorkoutExercise(
      id: "row-attempt", definition: base,
      sets: [
        .init(
          id: "set", number: 1, repetitions: 10, durationMS: nil, weightGrams: 20_000,
          completedAt: 1,
          components: [.init(id: WeightInventory.bag.id, name: "Backpack", grams: 20_000)])
      ],
      feelingTenths: WorkoutRIR.threeToFive.code, setStartedAt: nil,
      setWeightGrams: nil, setEndedAt: nil)
    let loads = DumbbellLoads.calculate(
      items: plates, handleGrams: 6000, mode: .pair, maximumPlates: nil)
    let baseline = try XCTUnwrap(
      GoalEngine.lastSessionGoal(target: target, previous: previous, loads: loads))
    XCTAssertEqual(baseline.repetitions, [10])
    XCTAssertEqual(baseline.load.grams, 20_000)
    XCTAssertEqual(baseline.load.displayedGrams, 10_000)
    let next = try XCTUnwrap(
      GoalEngine.suggestion(target: target, previous: previous, loads: loads))
    XCTAssertEqual(next.goal.repetitions, [11])
    XCTAssertEqual(next.goal.load.grams, 20_000)
  }

  func testWorkoutAndTransferKeepEquipmentAndMount() async throws {
    let repo = try fixtureRepository(path: ":memory:")
    try await repo.saveHandleWeight(grams: 2000)
    try await repo.saveMaximumPlatesPerEnd(2)
    for plate in plates where plate.isPlate == true { try await repo.saveWeightItem(plate) }
    var snapshot = try await repo.snapshot()
    var exercise = try XCTUnwrap(snapshot.exercises.first { $0.id == "bulgarians" })
    exercise.dumbbellMode = .pair
    try await repo.saveExercise(exercise)
    snapshot = try await repo.snapshot()
    let load = try XCTUnwrap(snapshot.loads([], for: exercise).last)
    let now = 1_798_560_000_000
    let workout = try await repo.startWorkout(
      scheduleID: "legs", now: now, loadOverrides: [exercise.id: load])
    let occurrence = try XCTUnwrap(workout.exercises.first)
    XCTAssertEqual(occurrence.definition.dumbbellMode, .pair)
    XCTAssertEqual(occurrence.goal?.load, load)
    try await repo.beginSet(
      workoutID: workout.id, exerciseID: occurrence.id, number: 1, now: now + 1)
    try await repo.recordSet(
      workoutID: workout.id, exerciseID: occurrence.id, number: 1, repetitions: 10,
      weightGrams: load.grams, load: load, now: now + 2)
    try await repo.saveHandleWeight(grams: 2250)
    let recorded = try await repo.workout(id: workout.id)
    XCTAssertEqual(recorded.exercises.first?.sets.first?.components, load.components)
    try await repo.cancelWorkout(id: workout.id, now: now + 3)
    let history = try await repo.workout(id: workout.id)
    let imported = try TrainingCSV.decode(TrainingCSV.encode([history]))
    XCTAssertEqual(imported.first?.exercises.first?.definition.dumbbellMode, .pair)
    XCTAssertEqual(imported.first?.exercises.first?.sets.first?.components, load.components)
  }
}
