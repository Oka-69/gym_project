import 'exercise_set.dart';

// Describes an exercise and the set records currently attached to it.
class Exercise {
  final String name;
  final String targetMuscle;
  final String imageUrl;
  final String instructions;
  final List<ExerciseSet> sets;

  Exercise({
    required this.name,
    required this.targetMuscle,
    required this.imageUrl,
    required this.instructions,
    required this.sets,
  });

  // Makes a workout copy with fresh default sets, so marking sets complete in
  // one workout does not modify the recommendation library's exercise.
  Exercise clone() {
    return Exercise(
      name: name,
      targetMuscle: targetMuscle,
      imageUrl: imageUrl,
      instructions: instructions,
      sets: [ExerciseSet(setNumber: 1, weight: null, reps: null)],
    );
  }

  Map<String, Object?> toMap() => {
    'name': name,
    'targetMuscle': targetMuscle,
    'imageUrl': imageUrl,
    'instructions': instructions,
    'sets': sets.map((set) => set.toMap()).toList(),
  };

  factory Exercise.fromMap(Map<String, Object?> map) {
    return Exercise(
      name: map['name'] as String,
      targetMuscle: map['targetMuscle'] as String,
      imageUrl: map['imageUrl'] as String,
      instructions: map['instructions'] as String,
      sets: (map['sets'] as List)
          .map(
            (set) => ExerciseSet.fromMap(Map<String, Object?>.from(set as Map)),
          )
          .toList(),
    );
  }

  void addSet() {
    final highestSetNumber = sets.fold<int>(
      0,
      (highest, set) => set.setNumber > highest ? set.setNumber : highest,
    );

    sets.add(
      ExerciseSet(setNumber: highestSetNumber + 1, weight: null, reps: null),
    );
  }
}
