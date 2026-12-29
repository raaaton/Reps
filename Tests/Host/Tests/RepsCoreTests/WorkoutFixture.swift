import Foundation

@testable import RepsCore

/// Historical test scenarios expect a populated library. Never repopulate a reopened file.
func fixtureRepository(path: String) throws -> RepsRepository {
  let db = try SQLiteDatabase(path: path)
  if try db.query("PRAGMA user_version").first?.integer("user_version") == 0 {
    try installWorkoutFixture(db)
  }
  return try RepsRepository(path: path, database: db)
}

func installWorkoutFixture(_ database: SQLiteDatabase) throws {
  try database.transaction {
    for statement in TrainingSchema.statements { try database.execute(statement) }
    let exercises = [
      ("bulgarians", "Bulgarians"), ("push-ups", "Push-ups"),
      ("pike-push-ups", "Pike Push-ups"), ("chin-ups", "Chin-ups"), ("l-sit", "L-sit"),
    ]
    for (position, exercise) in exercises.enumerated() {
      let timed = exercise.0 == "l-sit"
      try database.execute(
        "INSERT INTO exercises VALUES(?,?,?,4,?,?,NULL,1,?)",
        [
          .text(exercise.0), .text(exercise.1), .text(timed ? "duration" : "repetitions"),
          timed ? .null : .integer(8), timed ? .null : .integer(12), .integer(position),
        ]
      )
    }
    let schedules: [(String, String, Int, [String])] = [
      ("legs", "Legs", 2, ["bulgarians"]),
      ("push", "Push", 6, ["push-ups", "pike-push-ups"]),
      ("pull-abs", "Pull + Abs", 7, ["chin-ups", "l-sit"]),
    ]
    for schedule in schedules {
      try database.execute(
        "INSERT INTO schedules VALUES(?,?,?,1,NULL)",
        [.text(schedule.0), .text(schedule.1), .integer(schedule.2)])
      for (position, id) in schedule.3.enumerated() {
        try database.execute(
          "INSERT INTO schedule_exercises VALUES(?,?,?)",
          [.text(schedule.0), .text(id), .integer(position)])
      }
    }
    try database.execute("INSERT INTO preferences VALUES(1,180)")
    try database.execute("PRAGMA user_version=1")
  }
  try TrainingSchema.migrate(database)
  for (id, name, grams) in [
    ("river-book", "La rivière à l’envers", 900), ("cars-book", "1200 voitures", 2100),
    ("programming-books", "2 livres programmation", 1500),
  ] {
    try database.execute(
      "INSERT INTO weight_items(id,name,grams,enabled) VALUES(?,?,?,1)",
      [.text(id), .text(name), .integer(grams)])
  }
}
