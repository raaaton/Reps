import Foundation

extension RepsRepository {
  func readWeightItems() throws -> [WeightItem] {
    try database.query("SELECT * FROM weight_items ORDER BY name COLLATE NOCASE,id").map { row in
      WeightItem(
        id: try row.text("id"), name: try row.text("name"), grams: try row.integer("grams"),
        isEnabled: try row.integer("enabled") == 1, quantity: try row.integer("quantity"))
    }
  }
  public func saveWeightItem(_ proposed: WeightItem) throws {
    var item = proposed
    item.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !item.id.isEmpty, item.id != WeightInventory.bag.id, item.id != WeightInventory.barID,
      !item.name.isEmpty, item.grams > 0,
      (1...1000).contains(item.quantity)
    else {
      throw TrainingError.invalid(
        "Enter an item name, a positive unit weight and a quantity from 1 to 1,000.")
    }
    try TrainingText.validate(name: item.name, id: item.id)
    try database.transaction {
      var items = try readWeightItems().filter { $0.id != item.id }
      items.append(item)
      let loads = try WeightInventory.loads(
        items: items, maximumObjects: WeightLimitPreference.read(database),
        backpackGrams: WeightLimitPreference.backpackGrams(database))
      try validateBarWeight(WeightLimitPreference.barGrams(database), bagLoads: loads)
      try database.execute(
        "INSERT INTO weight_items(id,name,grams,enabled,quantity) VALUES(?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,grams=excluded.grams,enabled=excluded.enabled,quantity=excluded.quantity",
        [
          .text(item.id), .text(item.name), .integer(item.grams), .integer(item.isEnabled ? 1 : 0),
          .integer(item.quantity),
        ])
    }
  }
  public func saveMaximumWeightObjects(_ maximum: Int) throws {
    try database.transaction {
      let loads = try WeightInventory.loads(
        items: readWeightItems(), maximumObjects: maximum,
        backpackGrams: WeightLimitPreference.backpackGrams(database))
      try validateBarWeight(WeightLimitPreference.barGrams(database), bagLoads: loads)
      try database.execute(
        "UPDATE preferences SET maximum_weight_objects=? WHERE id=1", [.integer(maximum)])
    }
  }

  public func saveBackpackWeight(grams: Int) throws {
    guard grams > 0 else { throw TrainingError.invalid("Enter a positive backpack weight.") }
    try database.transaction {
      let loads = try WeightInventory.loads(
        items: readWeightItems(),
        maximumObjects: WeightLimitPreference.read(database), backpackGrams: grams)
      try validateBarWeight(WeightLimitPreference.barGrams(database), bagLoads: loads)
      try database.execute(
        "UPDATE preferences SET backpack_weight_grams=? WHERE id=1", [.integer(grams)])
    }
  }

  public func saveBarWeight(grams: Int) throws {
    try database.transaction { try writeBarWeight(grams: grams) }
  }

  func writeBarWeight(grams: Int) throws {
    let loads = try WeightInventory.loads(
      items: readWeightItems(), maximumObjects: WeightLimitPreference.read(database),
      backpackGrams: WeightLimitPreference.backpackGrams(database))
    try validateBarWeight(grams, bagLoads: loads)
    try database.execute(
      "UPDATE preferences SET bar_weight_grams=? WHERE id=1", [.integer(grams)])
  }

  private func validateBarWeight(_ grams: Int?, bagLoads: [AvailableLoad]) throws {
    guard let grams else { return }
    guard grams > 0, let highest = bagLoads.last?.grams, grams <= Int.max - highest else {
      throw TrainingError.invalid("Enter a valid positive bar weight.")
    }
  }

  public func deleteWeightItem(id: String) throws {
    try database.transaction {
      try database.execute("DELETE FROM weight_items WHERE id=?", [.text(id)])
    }
  }
  func validateLoad(_ load: AvailableLoad, grams: Int, for exercise: TrainingExercise? = nil) throws
  {
    guard load.grams == grams,
      exercise.map({ load.usesBar == ($0.barEnabled == true) }) ?? true,
      WeightInventory.isAvailable(
        load, items: try readWeightItems(),
        maximumObjects: try WeightLimitPreference.read(database),
        backpackGrams: try WeightLimitPreference.backpackGrams(database),
        barGrams: try WeightLimitPreference.barGrams(database)
      )
    else {
      throw TrainingError.invalid(
        "This load combination has changed. Choose the load again.")
    }
  }
}

// Older migrations also compute goals before the preference column is introduced.
enum WeightLimitPreference {
  static func barGrams(_ database: SQLiteDatabase) throws -> Int? {
    guard let row = try database.query("SELECT * FROM preferences WHERE id=1").first else {
      throw TrainingError.storage
    }
    guard row.values["bar_weight_grams"] != nil else { return nil }
    return try row.optionalInteger("bar_weight_grams")
  }

  static func backpackGrams(_ database: SQLiteDatabase) throws -> Int {
    guard let row = try database.query("SELECT * FROM preferences WHERE id=1").first else {
      throw TrainingError.storage
    }
    return row.values["backpack_weight_grams"] == nil
      ? 3000 : try row.integer("backpack_weight_grams")
  }

  static func read(_ database: SQLiteDatabase) throws -> Int {
    guard let row = try database.query("SELECT * FROM preferences WHERE id=1").first else {
      throw TrainingError.storage
    }
    return row.values["maximum_weight_objects"] == nil
      ? 10 : try row.integer("maximum_weight_objects")
  }
}
