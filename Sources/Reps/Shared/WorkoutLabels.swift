import Foundation
import RepsCore

// Display only; the database always stores integer milliseconds and grams.
enum WorkoutLabels {
  static func repetitionDescription(_ repetitions: [Int]) -> String {
    RepetitionNotation.groups(repetitions).map {
      "\($0.count) \($0.count == 1 ? "set" : "sets") of \($0.repetitions) repetitions"
    }.joined(separator: ", ")
  }

  static func goalTarget(_ goal: ExerciseGoal) -> String {
    if let reps = goal.repetitions { return RepetitionNotation.compact(reps) }
    if let durations = goal.durationsMS {
      return RepetitionNotation.groups(durations).map {
        "\($0.count)×\(seconds($0.repetitions)) s"
      }.joined(separator: " ")
    }
    return goal.definition.durationSeconds.map { "\(goal.definition.setCount)×\($0) s" }
      ?? "\(goal.definition.setCount) sets · untimed"
  }
  static func goalTargetDescription(_ goal: ExerciseGoal) -> String {
    if let reps = goal.repetitions { return repetitionDescription(reps) }
    if let durations = goal.durationsMS {
      return RepetitionNotation.groups(durations).map {
        "\($0.count) \($0.count == 1 ? "set" : "sets") of \(seconds($0.repetitions)) seconds"
      }.joined(separator: ", ")
    }
    return goalTarget(goal)
  }

  static func day(_ key: String) -> String {
    let parts = key.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return key }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .current
    guard
      let date = calendar.date(
        from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    else { return key }
    let formatter = DateFormatter()
    formatter.calendar = calendar
    formatter.timeZone = calendar.timeZone
    formatter.locale = Locale(identifier: "en")
    formatter.dateStyle = .long
    return formatter.string(from: date)
  }

  static func time(_ milliseconds: Int) -> String {
    let seconds = max(0, milliseconds / 1000)
    return String(format: "%d:%02d", seconds / 60, seconds % 60)
  }

  static func elapsed(_ milliseconds: Int) -> String {
    let seconds = max(0, milliseconds / 1000)
    let hours = seconds / 3600
    let minutes = seconds % 3600 / 60
    let remainder = seconds % 60
    return hours > 0 ? "\(hours) h \(minutes) min \(remainder) s" : "\(minutes) min \(remainder) s"
  }
  static func seconds(_ milliseconds: Int) -> String {
    (Double(milliseconds) / 1000).formatted(.number.precision(.fractionLength(0...1)))
  }

  static func weight(_ grams: Int) -> String {
    let whole = grams / 1000
    let remainder = grams % 1000
    guard remainder != 0 else { return String(whole) }
    var fraction = String(format: "%03d", remainder)
    while fraction.last == "0" { fraction.removeLast() }
    return "\(whole)\(Locale.current.decimalSeparator ?? ",")\(fraction)"
  }

  static func displayedLoad(_ grams: Int) -> String {
    (Decimal(grams) / 1000).formatted(.number.precision(.fractionLength(1)))
  }

  static func performance(_ set: WorkoutSet) -> String {
    let duration = set.durationMS ?? 0
    let hold = duration % 1000 == 0 ? time(duration) : "\(seconds(duration)) s"
    let result = set.repetitions.map { "\($0) reps" } ?? hold
    let load = AvailableLoad(grams: set.weightGrams, components: set.components ?? [])
    if load.dumbbellMode != nil {
      return "\(result) · \(load.weightTitle)"
    }
    let grams = set.totalWeightGrams ?? set.weightGrams
    let unit = (set.bodyWeightLoadGrams ?? 0) > 0 ? "kg total" : "kg"
    return "\(result) · \(displayedLoad(grams)) \(unit)"
  }

  static func reserveTitle(_ tracking: TrackingMode) -> String {
    tracking == .repetitions ? "RIR" : "Time in Reserve"
  }

  static func reserve(_ rir: WorkoutRIR, tracking: TrackingMode) -> String {
    switch (rir, tracking) {
    case (.failure, _): "Failure"
    case (.zeroToTwo, .repetitions): "0–2"
    case (.threeToFive, .repetitions): "3–5"
    case (.sixOrMore, .repetitions): "6+"
    case (.zeroToTwo, .duration): "A Little"
    case (.threeToFive, .duration): "Some"
    case (.sixOrMore, .duration): "Plenty"
    }
  }

  static func effort(_ code: Int, tracking: TrackingMode) -> String {
    if let rir = WorkoutRIR(rawValue: code) { return reserve(rir, tracking: tracking) }
    return "\(feeling(code)) / 10"
  }

  static func feeling(_ tenths: Int) -> String {
    (Double(tenths) / 10).formatted(.number.precision(.fractionLength(1)))
  }
}
