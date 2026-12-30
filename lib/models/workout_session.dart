// Snapshot of a finished workout used by the progress history.
// Immutable copy of one set's values at the time the workout was finished.
class WorkoutSetResult {
  final int setNumber;
  final double? weight;
  final int? reps;
  final bool isCompleted;

  const WorkoutSetResult({
    required this.setNumber,
    required this.weight,
    required this.reps,
    required this.isCompleted,
  });

  double get volumeKg {
    if (!isCompleted || weight == null || reps == null || reps! <= 0) {
      return 0;
    }

    return weight! * reps!;
  }

  Map<String, Object?> toMap() => {
    'setNumber': setNumber,
    'weight': weight,
    'reps': reps,
    'isCompleted': isCompleted,
  };

  factory WorkoutSetResult.fromMap(Map<String, Object?> map) {
    return WorkoutSetResult(
      setNumber: map['setNumber'] as int,
      weight: (map['weight'] as num?)?.toDouble(),
      reps: map['reps'] as int?,
      isCompleted: map['isCompleted'] as bool,
    );
  }
}

// Immutable exercise entry containing all set results from one session.
class WorkoutExerciseResult {
  final String exerciseName;
  final List<WorkoutSetResult> sets;

  WorkoutExerciseResult({
    required this.exerciseName,
    required List<WorkoutSetResult> sets,
  }) : sets = List.unmodifiable(sets);

  Map<String, Object?> toMap() => {
    'exerciseName': exerciseName,
    'sets': sets.map((set) => set.toMap()).toList(),
  };

  factory WorkoutExerciseResult.fromMap(Map<String, Object?> map) {
    return WorkoutExerciseResult(
      exerciseName: map['exerciseName'] as String,
      sets: (map['sets'] as List)
          .map(
            (set) =>
                WorkoutSetResult.fromMap(Map<String, Object?>.from(set as Map)),
          )
          .toList(),
    );
  }
}

// A completed workout snapshot used by both the completion and progress screens.
class WorkoutSession {
  final String workoutName;
  final DateTime completedAt;
  final Duration duration;
  final List<WorkoutExerciseResult> exerciseResults;

  WorkoutSession({
    required this.workoutName,
    required this.completedAt,
    required this.duration,
    required List<WorkoutExerciseResult> exerciseResults,
  }) : exerciseResults = List.unmodifiable(exerciseResults);

  int get completedExercises => exerciseResults.where((exercise) {
    return exercise.sets.isNotEmpty &&
        exercise.sets.every((set) => set.isCompleted);
  }).length;

  int get totalExercises => exerciseResults.length;

  int get completedSets => exerciseResults
      .expand((exercise) => exercise.sets)
      .where((set) => set.isCompleted)
      .length;

  int get totalSets => exerciseResults.fold(
    0,
    (total, exercise) => total + exercise.sets.length,
  );

  double get totalVolumeKg => exerciseResults
      .expand((exercise) => exercise.sets)
      .fold(0.0, (total, set) => total + set.volumeKg);

  Map<String, Object?> toMap() => {
    'workoutName': workoutName,
    'completedAt': completedAt.toIso8601String(),
    'durationSeconds': duration.inSeconds,
    'exerciseResults': exerciseResults
        .map((exercise) => exercise.toMap())
        .toList(),
  };

  factory WorkoutSession.fromMap(Map<String, Object?> map) {
    return WorkoutSession(
      workoutName: map['workoutName'] as String,
      completedAt: DateTime.parse(map['completedAt'] as String),
      duration: Duration(seconds: map['durationSeconds'] as int),
      exerciseResults: (map['exerciseResults'] as List)
          .map(
            (exercise) => WorkoutExerciseResult.fromMap(
              Map<String, Object?>.from(exercise as Map),
            ),
          )
          .toList(),
    );
  }
}
