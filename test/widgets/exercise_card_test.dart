import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_project/models/exercise.dart';
import 'package:gym_project/widgets/exercise_card.dart';

void main() {
  Exercise createExercise() {
    return Exercise(
      name: 'Bench Press',
      targetMuscle: 'Chest',
      imageUrl: '',
      instructions: '',
      sets: const [],
    ).clone();
  }

  Future<void> pumpExerciseCard(
    WidgetTester tester, {
    required Exercise exercise,
    required VoidCallback onSetCompleted,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExerciseCard(
              exercise: exercise,
              onSetCompleted: onSetCompleted,
              onDelete: () {},
              onChanged: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Add Set appends an independent blank set', (tester) async {
    final exercise = createExercise();
    var restTimerStarts = 0;
    await pumpExerciseCard(
      tester,
      exercise: exercise,
      onSetCompleted: () => restTimerStarts++,
    );

    await tester.ensureVisible(find.text('Add Set'));
    await tester.tap(find.text('Add Set'));
    await tester.pumpAndSettle();

    expect(exercise.sets, hasLength(2));
    expect(exercise.sets[1].setNumber, 2);
    expect(exercise.sets[1].weight, isNull);
    expect(exercise.sets[1].reps, isNull);
    expect(exercise.sets[1].isCompleted, isFalse);
    expect(restTimerStarts, 0);
  });

  testWidgets('completion styling and callback affect only the selected set', (
    tester,
  ) async {
    final exercise = createExercise();
    exercise.addSet();
    var restTimerStarts = 0;
    await pumpExerciseCard(
      tester,
      exercise: exercise,
      onSetCompleted: () => restTimerStarts++,
    );

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(exercise.sets[0].isCompleted, isTrue);
    expect(exercise.sets[1].isCompleted, isFalse);
    expect(restTimerStarts, 1);

    final completedRow = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('exercise-set-row-1')),
    );
    final normalRow = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('exercise-set-row-2')),
    );
    expect((completedRow.decoration! as BoxDecoration).color, isNotNull);
    expect(
      (completedRow.decoration! as BoxDecoration).color,
      isNot(Colors.transparent),
    );
    expect((normalRow.decoration! as BoxDecoration).color, Colors.transparent);
    expect(
      tester.widget<Checkbox>(find.byType(Checkbox).first).activeColor,
      Colors.green,
    );

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(exercise.sets[0].isCompleted, isFalse);
    expect(
      (tester
                  .widget<AnimatedContainer>(
                    find.byKey(const ValueKey('exercise-set-row-1')),
                  )
                  .decoration!
              as BoxDecoration)
          .color,
      Colors.transparent,
    );
    expect(restTimerStarts, 1);
  });
}
