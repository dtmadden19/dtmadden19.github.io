import 'dart:convert';
import 'package:drift/drift.dart';
import '../models/exercise.dart' as models;
import '../models/workout.dart' as models;
import '../models/set.dart' as models;
import '../utils/one_rep_max.dart';
import 'app_database.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static AppDatabase? _database;

  DatabaseHelper._init();

  AppDatabase get database {
    _database ??= AppDatabase();
    return _database!;
  }

  // Exercise CRUD operations
  Future<models.Exercise> createExercise(models.Exercise exercise) async {
    final id = await database.insertExercise(
      ExercisesCompanion.insert(
        name: exercise.name,
        notes: exercise.notes != null ? Value(exercise.notes!) : const Value.absent(),
        muscleGroup: exercise.muscleGroup != null ? Value(exercise.muscleGroup!) : const Value.absent(),
        createdAt: exercise.createdAt,
      ),
    );
    return exercise.copyWith(id: id);
  }

  Future<models.Exercise?> getExercise(int id) async {
    final exercise = await database.getExercise(id);
    if (exercise == null) return null;
    return models.Exercise(
      id: exercise.id,
      name: exercise.name,
      notes: exercise.notes,
      muscleGroup: exercise.muscleGroup,
      createdAt: exercise.createdAt,
    );
  }

  Future<List<models.Exercise>> getAllExercises() async {
    final exercises = await database.getAllExercises();
    return exercises.map((e) => models.Exercise(
      id: e.id,
      name: e.name,
      notes: e.notes,
      muscleGroup: e.muscleGroup,
      createdAt: e.createdAt,
    )).toList();
  }

  Future<int> updateExercise(models.Exercise exercise) async {
    if (exercise.id == null) return 0;
    final existing = await database.getExercise(exercise.id!);
    if (existing == null) return 0;
    await database.updateExercise(
      ExercisesCompanion(
        id: Value(exercise.id!),
        name: Value(exercise.name),
        notes: exercise.notes != null ? Value(exercise.notes!) : const Value.absent(),
        muscleGroup: exercise.muscleGroup != null ? Value(exercise.muscleGroup!) : const Value.absent(),
        createdAt: Value(exercise.createdAt),
      ),
    );
    return 1;
  }

  Future<int> deleteExercise(int id) async {
    return await database.deleteExercise(id);
  }

  // Workout CRUD operations
  Future<models.Workout> createWorkout(models.Workout workout) async {
    final id = await database.insertWorkout(
      WorkoutsCompanion.insert(
        name: workout.name,
        notes: workout.notes != null ? Value(workout.notes!) : const Value.absent(),
        startTime: workout.startTime,
        endTime: workout.endTime != null ? Value(workout.endTime!) : const Value.absent(),
        createdAt: workout.createdAt,
      ),
    );
    return workout.copyWith(id: id);
  }

  Future<models.Workout?> getWorkout(int id) async {
    final workout = await database.getWorkout(id);
    if (workout == null) return null;
    return models.Workout(
      id: workout.id,
      name: workout.name,
      notes: workout.notes,
      startTime: workout.startTime,
      endTime: workout.endTime,
      createdAt: workout.createdAt,
    );
  }

  Future<List<models.Workout>> getAllWorkouts() async {
    final workouts = await database.getAllWorkouts();
    return workouts.map((w) => models.Workout(
      id: w.id,
      name: w.name,
      notes: w.notes,
      startTime: w.startTime,
      endTime: w.endTime,
      createdAt: w.createdAt,
    )).toList();
  }

  Future<int> updateWorkout(models.Workout workout) async {
    if (workout.id == null) return 0;
    final existing = await database.getWorkout(workout.id!);
    if (existing == null) return 0;
    await database.updateWorkout(
      WorkoutsCompanion(
        id: Value(workout.id!),
        name: Value(workout.name),
        notes: workout.notes != null ? Value(workout.notes!) : const Value.absent(),
        startTime: Value(workout.startTime),
        endTime: workout.endTime != null ? Value(workout.endTime!) : const Value.absent(),
        createdAt: Value(workout.createdAt),
      ),
    );
    return 1;
  }

  Future<int> deleteWorkout(int id) async {
    return await database.deleteWorkout(id);
  }

  // Set CRUD operations
  Future<models.WorkoutSet> createSet(models.WorkoutSet set) async {
    final id = await database.insertSet(
      WorkoutSetsCompanion.insert(
        workoutId: set.workoutId,
        exerciseId: set.exerciseId,
        weight: set.weight != null ? Value(set.weight!) : const Value.absent(),
        reps: set.reps != null ? Value(set.reps!) : const Value.absent(),
        durationSeconds: set.durationSeconds != null ? Value(set.durationSeconds!) : const Value.absent(),
        distance: set.distance != null ? Value(set.distance!) : const Value.absent(),
        notes: set.notes != null ? Value(set.notes!) : const Value.absent(),
        setNumber: set.setNumber,
        createdAt: set.createdAt,
      ),
    );
    return set.copyWith(id: id);
  }

  Future<models.WorkoutSet?> getSet(int id) async {
    final workoutSet = await database.getSet(id);
    if (workoutSet == null) return null;
    return models.WorkoutSet(
      id: workoutSet.id,
      workoutId: workoutSet.workoutId,
      exerciseId: workoutSet.exerciseId,
      weight: workoutSet.weight,
      reps: workoutSet.reps,
      durationSeconds: workoutSet.durationSeconds,
      distance: workoutSet.distance,
      notes: workoutSet.notes,
      setNumber: workoutSet.setNumber,
      createdAt: workoutSet.createdAt,
    );
  }

  Future<List<models.WorkoutSet>> getSetsByWorkout(int workoutId) async {
    final workoutSets = await database.getSetsByWorkout(workoutId);
    return workoutSets.map((s) => models.WorkoutSet(
      id: s.id,
      workoutId: s.workoutId,
      exerciseId: s.exerciseId,
      weight: s.weight,
      reps: s.reps,
      durationSeconds: s.durationSeconds,
      distance: s.distance,
      notes: s.notes,
      setNumber: s.setNumber,
      createdAt: s.createdAt,
    )).toList();
  }

  Future<List<models.WorkoutSet>> getSetsByExercise(int exerciseId) async {
    final workoutSets = await database.getSetsByExercise(exerciseId);
    return workoutSets.map((s) => models.WorkoutSet(
      id: s.id,
      workoutId: s.workoutId,
      exerciseId: s.exerciseId,
      weight: s.weight,
      reps: s.reps,
      durationSeconds: s.durationSeconds,
      distance: s.distance,
      notes: s.notes,
      setNumber: s.setNumber,
      createdAt: s.createdAt,
    )).toList();
  }

  // Get sets from the most recent workout for an exercise
  Future<List<models.WorkoutSet>> getMostRecentWorkoutSetsForExercise(int exerciseId) async {
    final allSets = await getSetsByExercise(exerciseId);
    if (allSets.isEmpty) return [];
    
    // Find the most recent workout (by the most recent set's workout)
    final mostRecentWorkoutId = allSets.first.workoutId;
    
    // Get all sets from that workout for this exercise
    final workoutSets = await getSetsByWorkout(mostRecentWorkoutId);
    final exerciseSets = workoutSets
        .where((s) => s.exerciseId == exerciseId)
        .toList()
      ..sort((a, b) => a.setNumber.compareTo(b.setNumber));
    
    return exerciseSets;
  }

  Future<int> updateSet(models.WorkoutSet set) async {
    if (set.id == null) return 0;
    final existing = await database.getSet(set.id!);
    if (existing == null) return 0;
    await database.updateSet(
      WorkoutSetsCompanion(
        id: Value(set.id!),
        workoutId: Value(set.workoutId),
        exerciseId: Value(set.exerciseId),
        weight: set.weight != null ? Value(set.weight!) : const Value.absent(),
        reps: set.reps != null ? Value(set.reps!) : const Value.absent(),
        durationSeconds: set.durationSeconds != null ? Value(set.durationSeconds!) : const Value.absent(),
        distance: set.distance != null ? Value(set.distance!) : const Value.absent(),
        notes: set.notes != null ? Value(set.notes!) : const Value.absent(),
        setNumber: Value(set.setNumber),
        createdAt: Value(set.createdAt),
      ),
    );
    return 1;
  }

  Future<int> deleteSet(int id) async {
    return await database.deleteSet(id);
  }

  Future<void> close() async {
    // Drift database cleanup is handled automatically
    _database = null;
  }

  // 1RM calculation helpers
  Future<double?> getMax1RMForExercise(int exerciseId, {DateTime? beforeDate}) async {
    final sets = await getSetsByExercise(exerciseId);
    double? max1RM;
    
    for (final set in sets) {
      if (set.weight != null && set.reps != null) {
        if (beforeDate != null && set.createdAt.isAfter(beforeDate)) {
          continue;
        }
        final oneRM = calculate1RM(set.weight, set.reps);
        if (oneRM != null && (max1RM == null || oneRM > max1RM)) {
          max1RM = oneRM;
        }
      }
    }
    
    return max1RM;
  }

  Future<double?> getMonthlyMax1RMForExercise(int exerciseId, DateTime date) async {
    final startOfMonth = DateTime(date.year, date.month, 1);
    final endOfMonth = DateTime(date.year, date.month + 1, 1);
    final sets = await getSetsByExercise(exerciseId);
    double? max1RM;
    
    for (final set in sets) {
      if (set.weight != null && set.reps != null) {
        if (set.createdAt.isBefore(startOfMonth) || set.createdAt.isAfter(endOfMonth)) {
          continue;
        }
        final oneRM = calculate1RM(set.weight, set.reps);
        if (oneRM != null && (max1RM == null || oneRM > max1RM)) {
          max1RM = oneRM;
        }
      }
    }
    
    return max1RM;
  }

  // Backup/Restore functionality
  Future<String> exportDataToJson() async {
    final exercises = await getAllExercises();
    final workouts = await getAllWorkouts();
    final allSets = <models.WorkoutSet>[];
    
    // Get all sets for all workouts
    for (final workout in workouts) {
      if (workout.id != null) {
        final sets = await getSetsByWorkout(workout.id!);
        allSets.addAll(sets);
      }
    }

    final exportData = {
      'version': '1.0',
      'exported_at': DateTime.now().toIso8601String(),
      'exercises': exercises.map((e) => e.toMap()).toList(),
      'workouts': workouts.map((w) => w.toMap()).toList(),
      'sets': allSets.map((s) => s.toMap()).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(exportData);
  }

  Future<void> importDataFromJson(String jsonString) async {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    
    // Import exercises
    if (decoded['exercises'] != null) {
      final exercisesList = decoded['exercises'] as List<dynamic>;
      for (final exerciseMap in exercisesList) {
        final exercise = models.Exercise.fromMap(exerciseMap as Map<String, dynamic>);
        final companion = ExercisesCompanion(
          id: exercise.id != null ? Value(exercise.id!) : const Value.absent(),
          name: Value(exercise.name),
          notes: exercise.notes != null ? Value(exercise.notes!) : const Value.absent(),
          muscleGroup: exercise.muscleGroup != null ? Value(exercise.muscleGroup!) : const Value.absent(),
          createdAt: Value(exercise.createdAt),
        );
        await database.into(database.exercises).insert(
          companion,
          onConflict: DoUpdate((old) => companion),
        );
      }
    }

    // Import workouts
    if (decoded['workouts'] != null) {
      final workoutsList = decoded['workouts'] as List<dynamic>;
      for (final workoutMap in workoutsList) {
        final workout = models.Workout.fromMap(workoutMap as Map<String, dynamic>);
        final companion = WorkoutsCompanion(
          id: workout.id != null ? Value(workout.id!) : const Value.absent(),
          name: Value(workout.name),
          notes: workout.notes != null ? Value(workout.notes!) : const Value.absent(),
          startTime: Value(workout.startTime),
          endTime: workout.endTime != null ? Value(workout.endTime!) : const Value.absent(),
          createdAt: Value(workout.createdAt),
        );
        await database.into(database.workouts).insert(
          companion,
          onConflict: DoUpdate((old) => companion),
        );
      }
    }

    // Import sets
    if (decoded['sets'] != null) {
      final setsList = decoded['sets'] as List<dynamic>;
      for (final setMap in setsList) {
        final set = models.WorkoutSet.fromMap(setMap as Map<String, dynamic>);
        final companion = WorkoutSetsCompanion(
          id: set.id != null ? Value(set.id!) : const Value.absent(),
          workoutId: Value(set.workoutId),
          exerciseId: Value(set.exerciseId),
          weight: set.weight != null ? Value(set.weight!) : const Value.absent(),
          reps: set.reps != null ? Value(set.reps!) : const Value.absent(),
          durationSeconds: set.durationSeconds != null ? Value(set.durationSeconds!) : const Value.absent(),
          distance: set.distance != null ? Value(set.distance!) : const Value.absent(),
          notes: set.notes != null ? Value(set.notes!) : const Value.absent(),
          setNumber: Value(set.setNumber),
          createdAt: Value(set.createdAt),
        );
        await database.into(database.workoutSets).insert(
          companion,
          onConflict: DoUpdate((old) => companion),
        );
      }
    }
  }
}
