import 'package:drift/drift.dart';
import 'database_connection_stub.dart'
    if (dart.library.io) 'database_connection.dart';

part 'app_database.g.dart';

class Exercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get muscleGroup => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class Workouts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class WorkoutSets extends Table {
  @override
  String get tableName => 'sets';
  
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutId => integer()();
  IntColumn get exerciseId => integer()();
  RealColumn get weight => real().nullable()();
  IntColumn get reps => integer().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  RealColumn get distance => real().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get setNumber => integer()();
  DateTimeColumn get createdAt => dateTime()();
}

@DriftDatabase(tables: [Exercises, Workouts, WorkoutSets])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openNativeConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        // Create indexes - note: WorkoutSets table is named 'sets' in the database
        await customStatement('CREATE INDEX IF NOT EXISTS idx_sets_workout_id ON sets(workout_id)');
        await customStatement('CREATE INDEX IF NOT EXISTS idx_sets_exercise_id ON sets(exercise_id)');
        await customStatement('CREATE INDEX IF NOT EXISTS idx_workouts_start_time ON workouts(start_time)');
      },
    );
  }

  // Exercise queries
  Future<List<Exercise>> getAllExercises() => select(exercises).get();
  Future<Exercise?> getExercise(int id) => (select(exercises)..where((e) => e.id.equals(id))).getSingleOrNull();
  Future<int> insertExercise(ExercisesCompanion exercise) => into(exercises).insert(exercise);
  Future<bool> updateExercise(ExercisesCompanion exercise) => update(exercises).replace(exercise);
  Future<int> deleteExercise(int id) => (delete(exercises)..where((e) => e.id.equals(id))).go();

  // Workout queries
  Future<List<Workout>> getAllWorkouts() => (select(workouts)..orderBy([(w) => OrderingTerm.desc(w.startTime)])).get();
  Future<Workout?> getWorkout(int id) => (select(workouts)..where((w) => w.id.equals(id))).getSingleOrNull();
  Future<int> insertWorkout(WorkoutsCompanion workout) => into(workouts).insert(workout);
  Future<bool> updateWorkout(WorkoutsCompanion workout) => update(workouts).replace(workout);
  Future<int> deleteWorkout(int id) => (delete(workouts)..where((w) => w.id.equals(id))).go();

  // Set queries
  Future<List<WorkoutSet>> getSetsByWorkout(int workoutId) => (select(workoutSets)
        ..where((s) => s.workoutId.equals(workoutId))
        ..orderBy([(s) => OrderingTerm.asc(s.exerciseId), (s) => OrderingTerm.asc(s.setNumber)]))
      .get();
  Future<List<WorkoutSet>> getSetsByExercise(int exerciseId) => (select(workoutSets)
        ..where((s) => s.exerciseId.equals(exerciseId))
        ..orderBy([(s) => OrderingTerm.desc(s.createdAt)]))
      .get();
  Future<WorkoutSet?> getSet(int id) => (select(workoutSets)..where((s) => s.id.equals(id))).getSingleOrNull();
  Future<int> insertSet(WorkoutSetsCompanion set) => into(workoutSets).insert(set);
  Future<bool> updateSet(WorkoutSetsCompanion set) => update(workoutSets).replace(set);
  Future<int> deleteSet(int id) => (delete(workoutSets)..where((s) => s.id.equals(id))).go();
}

