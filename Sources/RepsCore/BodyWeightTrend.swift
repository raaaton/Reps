import Foundation

public enum BodyWeightMetric: Sendable { case weight, muscle }

public struct BodyWeightPoint: Identifiable, Equatable, Sendable {
  public let measurement: BodyWeightMeasurement
  public let date: Date
  public var id: String { measurement.id }
  public let grams: Int
  public var kilograms: Double { Double(grams) / 1000 }
}

public enum BodyWeightTrend {
  public static func points(
    measurements: [BodyWeightMeasurement], period: ChartPeriod, ending: Date,
    metric: BodyWeightMetric = .weight, calendar: Calendar = .current
  ) -> [BodyWeightPoint] {
    let since = period.startDate(ending: ending, calendar: calendar)
    var local = Calendar(identifier: .gregorian)
    local.timeZone = calendar.timeZone
    let lastDay = local.startOfDay(for: ending)
    return measurements.compactMap { measurement in
      let value = metric == .muscle ? measurement.muscleGrams : measurement.grams
      guard let grams = value, measurement.grams > 0,
        let date = TrainingAnalytics.date(for: measurement.dayKey, calendar: local),
        date >= since, date <= lastDay
      else { return nil }
      return BodyWeightPoint(measurement: measurement, date: date, grams: grams)
    }.sorted { $0.date < $1.date }
  }
  public static func deltaGrams(points: [BodyWeightPoint]) -> Int? {
    guard points.count > 1, let first = points.first, let last = points.last else { return nil }
    return last.grams - first.grams
  }
}
