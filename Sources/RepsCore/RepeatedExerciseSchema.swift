enum RepeatedExerciseSchema {
  static func migrate(_ database: SQLiteDatabase) throws {
    try database.execute(
      """
      CREATE TABLE schedule_exercises_new(
        schedule_id TEXT NOT NULL REFERENCES schedules(id) ON DELETE CASCADE,
        assignment_id TEXT NOT NULL, exercise_id TEXT NOT NULL REFERENCES exercises(id),
        position INTEGER NOT NULL CHECK(position>=0),
        set_count INTEGER NOT NULL DEFAULT 4 CHECK(set_count>0), goal_payload TEXT,
        PRIMARY KEY(schedule_id,assignment_id), UNIQUE(schedule_id,position)
      )
      """)
    try database.execute(
      """
      INSERT INTO schedule_exercises_new
      SELECT schedule_id,exercise_id,exercise_id,position,set_count,goal_payload FROM schedule_exercises
      """)
    try database.execute("ALTER TABLE schedule_variants RENAME TO schedule_variants_old")
    try database.execute("DROP TABLE schedule_exercises")
    try database.execute("ALTER TABLE schedule_exercises_new RENAME TO schedule_exercises")
    try database.execute(
      """
      CREATE TABLE schedule_variants(
        schedule_id TEXT NOT NULL, assignment_id TEXT NOT NULL, variant_id TEXT NOT NULL,
        PRIMARY KEY(schedule_id,assignment_id),
        FOREIGN KEY(schedule_id,assignment_id)
          REFERENCES schedule_exercises(schedule_id,assignment_id) ON DELETE CASCADE
      )
      """)
    try database.execute("INSERT INTO schedule_variants SELECT * FROM schedule_variants_old")
    try database.execute("DROP TABLE schedule_variants_old")
    try database.execute(
      """
      CREATE TABLE workout_exercises_new(
        id TEXT PRIMARY KEY, workout_id TEXT NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
        catalogue_id TEXT NOT NULL, name TEXT NOT NULL,
        tracking TEXT NOT NULL CHECK(tracking IN ('repetitions','duration')),
        set_count INTEGER NOT NULL CHECK(set_count>0), minimum_reps INTEGER, maximum_reps INTEGER,
        duration_seconds INTEGER, position INTEGER NOT NULL CHECK(position>=0),
        feeling_tenths INTEGER CHECK(feeling_tenths BETWEEN 0 AND 100), set_started_at INTEGER,
        set_weight_grams INTEGER CHECK(set_weight_grams>=0),
        set_ended_at INTEGER CHECK(set_ended_at>set_started_at), set_load_components TEXT,
        body_weight_percentage INTEGER CHECK(body_weight_percentage BETWEEN 0 AND 100),
        bar_enabled INTEGER CHECK(bar_enabled=1), workout_rir INTEGER CHECK(workout_rir BETWEEN 1001 AND 1004),
        assignment_id TEXT, UNIQUE(workout_id,position)
      )
      """)
    try database.execute("INSERT INTO workout_exercises_new SELECT *,NULL FROM workout_exercises")
    try database.execute("DROP TABLE workout_exercises")
    try database.execute("ALTER TABLE workout_exercises_new RENAME TO workout_exercises")
    try ExerciseVariantSchema.installWorkoutLock(database)
    try database.execute("PRAGMA user_version=25")
  }
}
