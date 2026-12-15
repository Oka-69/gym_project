import 'package:flutter_test/flutter_test.dart';
import 'package:gym_project/models/exercise.dart';

void main() {
  Exercise createExercise() {
    return Exercise(
      name: 'Bench Press',
      targetMuscle: 'Chest',
      imageUrl: '',
      instructions: '',
      sets: const [],
    );
  }

  test('cloned exercises start with one blank, incomplete set', () {
    final exercise = createExercise().clone();

    expect(exercise.sets, hasLength(1));
    expect(exercise.sets.single.setNumber, 1);
    expect(exercise.sets.single.weight, isNull);
    expect(exercise.sets.single.reps, isNull);
    expect(exercise.sets.single.isCompleted, isFalse);
  });

  test('added sets have unique numbers and blank independent values', () {
    final exercise = createExercise().clone();
    exercise.sets.single
      ..weight = 60
      ..reps = 8
      ..isCompleted = true;

    exercise.addSet();
    exercise.addSet();

    expect(exercise.sets.map((set) => set.setNumber), [1, 2, 3]);
    expect(exercise.sets.first.weight, 60);
    expect(exercise.sets.first.reps, 8);
    expect(exercise.sets.first.isCompleted, isTrue);
    for (final set in exercise.sets.skip(1)) {
      expect(set.weight, isNull);
      expect(set.reps, isNull);
      expect(set.isCompleted, isFalse);
    }
  });
}
