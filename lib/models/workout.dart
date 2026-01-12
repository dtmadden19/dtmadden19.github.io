class Workout {
  final int? id;
  final String name;
  final String? notes;
  final DateTime startTime;
  final DateTime? endTime;
  final DateTime createdAt;

  Workout({
    this.id,
    required this.name,
    this.notes,
    required this.startTime,
    this.endTime,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'notes': notes,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Workout.fromMap(Map<String, dynamic> map) {
    return Workout(
      id: map['id'] as int?,
      name: map['name'] as String,
      notes: map['notes'] as String?,
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: map['end_time'] != null 
          ? DateTime.parse(map['end_time'] as String) 
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Workout copyWith({
    int? id,
    String? name,
    String? notes,
    DateTime? startTime,
    DateTime? endTime,
    DateTime? createdAt,
  }) {
    return Workout(
      id: id ?? this.id,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
