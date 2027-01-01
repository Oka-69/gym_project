import 'exercise.dart';

// A named workout plan containing the exercises shown on a workout day.
class WorkoutDay {
  final String title;
  final String subtitle;
  final List<Exercise> exercises;

  WorkoutDay({
    required this.title,
    required this.subtitle,
    required this.exercises,
  });

  Map<String, Object?> toMap() => {
    'title': title,
    'subtitle': subtitle,
    'exercises': exercises.map((exercise) => exercise.toMap()).toList(),
  };

  factory WorkoutDay.fromMap(Map<String, Object?> map) {
    return WorkoutDay(
      title: map['title'] as String,
      subtitle: map['subtitle'] as String,
      exercises: (map['exercises'] as List)
          .map(
            (exercise) =>
                Exercise.fromMap(Map<String, Object?>.from(exercise as Map)),
          )
          .toList(),
    );
  }
}
