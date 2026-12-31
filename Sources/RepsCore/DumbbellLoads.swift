import Foundation

public enum DumbbellMode: Int, Codable, Hashable, Sendable {
  case single = 1
  case pair = 2

  public var endCount: Int { rawValue * 2 }
}

public enum DumbbellLoads {
  public static let handleID = "base-dumbbell-handle"
  private static let platePrefix = "dumbbell-end-"

  public static func endNumber(for component: LoadComponent) -> Int? {
    guard component.id.hasPrefix(platePrefix) else { return nil }
    return Int(component.id.dropFirst(platePrefix.count).prefix(while: { $0 != ":" }))
  }

  public static func plateCountsByEnd(for load: AvailableLoad) -> [[Int: Int]] {
    guard let mode = load.dumbbellMode else { return [] }
    var ends = Array(repeating: [Int: Int](), count: mode.endCount)
    for plate in load.components {
      guard let end = endNumber(for: plate), (1...ends.count).contains(end),
        plate.quantity > 0, plate.unitGrams > 0
      else { continue }
      ends[end - 1][plate.unitGrams, default: 0] += plate.quantity
    }
    return ends
  }

  public static func isAvailable(
    _ load: AvailableLoad, items: [WeightItem], handleGrams: Int, mode: DumbbellMode,
    maximumPlates: Int?
  ) -> Bool {
    guard handleGrams > 0 else { return false }
    let (handles, overflow) = handleGrams.multipliedReportingOverflow(by: mode.rawValue)
    guard !overflow, load.grams >= handles, load.dumbbellMode == mode,
      let handle = load.components.first(where: { $0.id == handleID }),
      handle.grams == handles, Set(load.components.map(\.id)).count == load.components.count
    else { return false }
    let diskMass = load.grams - handles
    let ends = mode.endCount
    guard diskMass.isMultiple(of: ends) else { return false }
    let endMass = diskMass / ends
    let inventory = items.filter { $0.isPlate == true && $0.isEnabled }
    var remaining = Dictionary(inventory.map { ($0.id, $0.quantity) }, uniquingKeysWith: min)
    let byID = Dictionary(inventory.map { ($0.id, $0.grams) }, uniquingKeysWith: min)
    var massLeft = Array(repeating: endMass, count: ends)
    var slotsLeft = Array(repeating: maximumPlates ?? Int.max, count: ends)
    for plate in load.components where plate.id != handleID {
      guard let end = endNumber(for: plate), (1...ends).contains(end),
        let separator = plate.id.firstIndex(of: ":"),
        plate.quantity > 0, plate.grams > 0
      else { return false }
      let id = String(plate.id[plate.id.index(after: separator)...])
      guard let grams = byID[id], let count = remaining[id], count >= plate.quantity,
        plate.grams.isMultiple(of: plate.quantity), plate.unitGrams == grams,
        massLeft[end - 1] >= plate.grams, slotsLeft[end - 1] >= plate.quantity
      else { return false }
      remaining[id] = count - plate.quantity
      massLeft[end - 1] -= plate.grams
      slotsLeft[end - 1] -= plate.quantity
    }
    return massLeft.allSatisfy { $0 == 0 }
  }

  private struct End {
    let used: [(index: Int, count: Int)]
    let count: Int
  }

  public static func calculate(
    items: [WeightItem], handleGrams: Int, mode: DumbbellMode, maximumPlates: Int?
  ) -> [AvailableLoad] {
    guard handleGrams > 0 else { return [] }
    let (handles, overflow) = handleGrams.multipliedReportingOverflow(by: mode.rawValue)
    guard !overflow else { return [] }
    let handle = LoadComponent(
      id: handleID, name: "Handle", grams: handles, quantity: mode.rawValue)
    let plates = items.filter {
      $0.isPlate == true && $0.isEnabled && $0.grams > 0 && $0.quantity > 0
    }
    .sorted { ($0.grams, $0.id) > ($1.grams, $1.id) }
    var stock = plates.map(\.quantity)
    let ends = mode.endCount
    let total = plates.reduce(0) { total, plate in
      let (grams, productOverflow) = plate.grams.multipliedReportingOverflow(by: plate.quantity)
      let (sum, sumOverflow) = total.addingReportingOverflow(grams)
      return productOverflow || sumOverflow ? Int.max : sum
    }
    let maxMass = min(total, Int.max - handles) / ends
    var candidates: [Int: [End]] = [:]
    var used: [(index: Int, count: Int)] = []
    func collect(from start: Int, mass: Int, count: Int) {
      if count > 0 { candidates[mass, default: []].append(End(used: used, count: count)) }
      for index in start..<plates.count {
        let grams = plates[index].grams
        let limit = min(stock[index], (maxMass - mass) / grams, (maximumPlates ?? Int.max) - count)
        guard limit > 0 else { continue }
        for copies in 1...limit {
          used.append((index, copies))
          collect(from: index + 1, mass: mass + copies * grams, count: count + copies)
          used.removeLast()
        }
      }
    }
    collect(from: 0, mass: 0, count: 0)

    var result = [AvailableLoad(grams: handles, components: [handle])]
    for mass in candidates.keys.sorted() {
      guard let options = candidates[mass]?.sorted(by: { $0.count < $1.count }) else { continue }
      var layout: [End] = []
      func fill(from start: Int) -> Bool {
        if layout.count == ends { return true }
        for index in start..<options.count {
          let end = options[index]
          guard end.used.allSatisfy({ stock[$0.index] >= $0.count }) else { continue }
          for entry in end.used { stock[entry.index] -= entry.count }
          layout.append(end)
          let found = fill(from: index)
          for entry in end.used { stock[entry.index] += entry.count }
          if found { return true }
          layout.removeLast()
        }
        return false
      }
      guard fill(from: 0) else { continue }
      let components = layout.enumerated().flatMap { end, option in
        option.used.map { index, count in
          let plate = plates[index]
          return LoadComponent(
            id: "\(platePrefix)\(end + 1):\(plate.id)", name: plate.name,
            grams: plate.grams * count, quantity: count)
        }
      }
      result.append(AvailableLoad(grams: handles + mass * ends, components: [handle] + components))
    }
    return result
  }
}
