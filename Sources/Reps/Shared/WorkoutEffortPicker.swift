import RepsCore
import SwiftUI

struct WorkoutEffortPicker: View {
  let tracking: TrackingMode
  @Binding var effort: Int?
  var legacy: Int? = nil
  var allowsEmpty = false

  var body: some View {
    Picker(WorkoutLabels.reserveTitle(tracking), selection: $effort) {
      if allowsEmpty || effort == nil {
        Text("Choose").tag(nil as Int?)
      }
      if let legacy, WorkoutRIR(rawValue: legacy) == nil {
        Text("Feeling \(WorkoutLabels.feeling(legacy)) / 10").tag(Optional(legacy))
      }
      ForEach(WorkoutRIR.allCases, id: \.self) { reserve in
        Text(WorkoutLabels.reserve(reserve, tracking: tracking)).tag(Optional(reserve.code))
      }
    }
  }

  static func prompt(for tracking: TrackingMode) -> String {
    if tracking == .repetitions {
      "Estimate how many more reps you could have completed on the last set. Choose Failure if you attempted another rep and couldn't finish it."
    } else {
      "Estimate how much longer you could have held the last set. Choose Failure if you couldn't hold the position any longer."
    }
  }
}

struct RecordedEffortRow: View {
  let code: Int
  let tracking: TrackingMode

  var body: some View {
    if let rir = WorkoutRIR(rawValue: code) {
      LabeledContent(
        WorkoutLabels.reserveTitle(tracking), value: WorkoutLabels.reserve(rir, tracking: tracking))
    } else {
      LabeledContent("Feeling", value: "\(WorkoutLabels.feeling(code)) / 10")
    }
  }
}
