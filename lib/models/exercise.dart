class Exercise {
  final int? id;
  final String name;
  final String? notes;
  final String? muscleGroup;
  final DateTime createdAt;

  Exercise({
    this.id,
    required this.name,
    this.notes,
    this.muscleGroup,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'notes': notes,
      'muscle_group': muscleGroup,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Exercise.fromMap(Map<String, dynamic> map) {
    return Exercise(
      id: map['id'] as int?,
      name: map['name'] as String,
      notes: map['notes'] as String?,
      muscleGroup: map['muscle_group'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Exercise copyWith({
    int? id,
    String? name,
    String? notes,
    String? muscleGroup,
    DateTime? createdAt,
  }) {
    return Exercise(
      id: id ?? this.id,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
