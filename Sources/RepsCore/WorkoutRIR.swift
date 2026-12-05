/// Repetitions in reserve reported after the final set of an exercise.
public enum WorkoutRIR: Int, CaseIterable, Sendable {
  case failure = 1001
  case zeroToTwo = 1002
  case threeToFive = 1003
  case sixOrMore = 1004

  // Keep the existing workout and transfer integer distinct from legacy 0–100 ratings.
  public var code: Int { rawValue }

  public static func isValidEffort(_ code: Int) -> Bool {
    (0...100).contains(code) || Self(rawValue: code) != nil
  }

  static func canIncreaseLoad(_ code: Int) -> Bool {
    switch Self(rawValue: code) {
    case .failure, .zeroToTwo: false
    case .threeToFive, .sixOrMore: true
    case nil: code < 90
    }
  }

  static func canIncreaseReps(_ code: Int) -> Bool {
    switch Self(rawValue: code) {
    case .failure, .zeroToTwo: false
    case .threeToFive, .sixOrMore: true
    case nil: code < 80
    }
  }

  static func shouldDecreaseLoad(_ code: Int) -> Bool {
    Self(rawValue: code) == .failure || (91...100).contains(code)
  }

  static func legacySQL(_ code: Int?) -> SQLValue {
    guard let code, (0...100).contains(code) else { return .null }
    return .integer(code)
  }

  static func rirSQL(_ code: Int?) -> SQLValue {
    guard let code, Self(rawValue: code) != nil else { return .null }
    return .integer(code)
  }
}
