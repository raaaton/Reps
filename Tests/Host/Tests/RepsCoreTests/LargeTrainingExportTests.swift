import Foundation
import XCTest

@testable import RepsCore

final class LargeTrainingExportTests: XCTestCase {
  func testJSONAndCSVRoundTripAbovePreviousSizeLimit() async throws {
    let now = 1_798_560_000_000
    let repository = try fixtureRepository(path: ":memory:")
    var archive = try await repository.exportTraining(now: now)
    let name = String(repeating: "a", count: 4000)
    archive.contents.workouts = (0..<2650).map { index in
      WorkoutSession(
        id: "workout-\(index)", scheduleID: "manual", name: name, dayKey: "2026-12-29",
        startedAt: now - 60_000, endedAt: now - 30_000, status: .cancelled, restSeconds: 180,
        exercises: [], rest: nil)
    }

    let json = try archive.encoded()
    XCTAssertGreaterThan(json.count, 10 * 1024 * 1024)
    XCTAssertEqual(try TrainingArchive.decode(json).contents.workouts, archive.contents.workouts)

    let csv = try TrainingCSV.encode(archive.contents.workouts)
    XCTAssertGreaterThan(csv.count, 10 * 1024 * 1024)
    XCTAssertEqual(try TrainingCSV.decode(csv), archive.contents.workouts)
  }
}
