import Foundation

// Each bit represents one ISO weekday, Monday first. Keep past plans even after deletion.
enum AttendancePlan {
  static func record(_ db: SQLiteDatabase, day: String = WorkoutClock.dayKey(WorkoutClock.now))
    throws
  {
    let mask = try db.query("SELECT weekday FROM schedules WHERE enabled=1").reduce(0) {
      $0 | (1 << (try $1.integer("weekday") - 1))
    }
    let previous = try db.query(
      "SELECT mask FROM attendance_plan WHERE day<=? ORDER BY day DESC LIMIT 1", [.text(day)]
    ).first?.integer("mask")
    guard mask != previous else { return }
    try db.execute(
      "INSERT OR REPLACE INTO attendance_plan VALUES(?,?)", [.text(day), .integer(mask)])
  }

  static func bootstrap(_ db: SQLiteDatabase) throws {
    // Older versions never saved creation dates. Count only evidence for that plan and weekday.
    let today = WorkoutClock.dayKey(WorkoutClock.now)
    var mask = 0
    for row in try db.query(
      """
      SELECT s.weekday, MIN(w.day_key) AS first_day FROM schedules s
      JOIN workouts w ON w.schedule_id=s.id
      WHERE s.enabled=1 AND w.status='completed' AND w.day_key<?
        AND CAST(strftime('%w',w.day_key) AS INTEGER)=s.weekday%7
      GROUP BY s.weekday ORDER BY first_day
      """, [.text(today)])
    {
      mask |= 1 << (try row.integer("weekday") - 1)
      try db.execute(
        "INSERT OR REPLACE INTO attendance_plan VALUES(?,?)",
        [.text(try row.text("first_day")), .integer(mask)])
    }
    try record(db, day: today)
  }
}
