import RepsCore
import SwiftUI

struct ProgressFactLabel: View {
  let fact: ProgressFact
  var body: some View {
    switch fact {
    case .repetitionsAdded(let delta, let grams):
      Text("\(delta) more repetition(s) at \(WorkoutLabels.displayedLoad(grams)) kg")
    case .durationAdded(let delta, let grams):
      Text(
        "\(WorkoutLabels.seconds(delta)) more seconds at \(WorkoutLabels.displayedLoad(grams)) kg")
    case .effortLower(let previous, let current):
      Text(
        "Reported effort: \(WorkoutLabels.feeling(previous)) → \(WorkoutLabels.feeling(current))")
    case .reserveHigher(let previous, let current, let tracking):
      Text(
        "\(WorkoutLabels.reserveTitle(tracking)): \(WorkoutLabels.reserve(previous, tracking: tracking)) → \(WorkoutLabels.reserve(current, tracking: tracking))"
      )
    case .loadChanged(let previous, let current):
      Text(
        "Load used: \(WorkoutLabels.displayedLoad(previous)) → \(WorkoutLabels.displayedLoad(current)) kg"
      )
    }
  }
}
