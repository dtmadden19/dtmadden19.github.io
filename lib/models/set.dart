class WorkoutSet {
  final int? id;
  final int workoutId;
  final int exerciseId;
  final double? weight;
  final int? reps;
  final int? durationSeconds;
  final double? distance;
  final String? notes;
  final int setNumber;
  final DateTime createdAt;

  WorkoutSet({
    this.id,
    required this.workoutId,
    required this.exerciseId,
    this.weight,
    this.reps,
    this.durationSeconds,
    this.distance,
    this.notes,
    required this.setNumber,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'workout_id': workoutId,
      'exercise_id': exerciseId,
      'weight': weight,
      'reps': reps,
      'duration_seconds': durationSeconds,
      'distance': distance,
      'notes': notes,
      'set_number': setNumber,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory WorkoutSet.fromMap(Map<String, dynamic> map) {
    return WorkoutSet(
      id: map['id'] as int?,
      workoutId: map['workout_id'] as int,
      exerciseId: map['exercise_id'] as int,
      weight: map['weight'] != null ? (map['weight'] as num).toDouble() : null,
      reps: map['reps'] as int?,
      durationSeconds: map['duration_seconds'] as int?,
      distance: map['distance'] != null 
          ? (map['distance'] as num).toDouble() 
          : null,
      notes: map['notes'] as String?,
      setNumber: map['set_number'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  WorkoutSet copyWith({
    int? id,
    int? workoutId,
    int? exerciseId,
    double? weight,
    int? reps,
    int? durationSeconds,
    double? distance,
    String? notes,
    int? setNumber,
    DateTime? createdAt,
  }) {
    return WorkoutSet(
      id: id ?? this.id,
      workoutId: workoutId ?? this.workoutId,
      exerciseId: exerciseId ?? this.exerciseId,
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      distance: distance ?? this.distance,
      notes: notes ?? this.notes,
      setNumber: setNumber ?? this.setNumber,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
