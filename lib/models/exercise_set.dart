// Mutable record for one planned set; the checkbox updates isCompleted.
class ExerciseSet {
  int setNumber;
  double? weight;
  int? reps;
  bool isCompleted;

  ExerciseSet({
    required this.setNumber,
    required this.weight,
    required this.reps,
    this.isCompleted = false,
  });

  Map<String, Object?> toMap() => {
    'setNumber': setNumber,
    'weight': weight,
    'reps': reps,
    'isCompleted': isCompleted,
  };

  factory ExerciseSet.fromMap(Map<String, Object?> map) {
    return ExerciseSet(
      setNumber: map['setNumber'] as int,
      weight: (map['weight'] as num?)?.toDouble(),
      reps: map['reps'] as int?,
      isCompleted: map['isCompleted'] as bool? ?? false,
    );
  }
}
