import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_project/widgets/exercise_recommendation_selector.dart';

void main() {
  testWidgets('arrow controls change muscle group without layout overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExerciseRecommendationSelector(onExerciseSelected: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final selectedGroup = find.byKey(const ValueKey('selected-muscle-group'));
    expect(
      find.descendant(of: selectedGroup, matching: find.text('Chest')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('previous-muscle-group')),
          )
          .onPressed,
      isNull,
    );

    const groups = {
      'Back': 'Lat Pulldown',
      'Legs': 'Hack Squat',
      'Arms': 'Cable Curls',
      'Shoulders': 'Dumbbell Lateral Raise',
      'Core': 'Cable Kneeling Crunch',
    };
    for (final entry in groups.entries) {
      await tester.tap(find.byKey(const ValueKey('next-muscle-group')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: selectedGroup, matching: find.text(entry.key)),
        findsOneWidget,
      );
      expect(find.text(entry.value), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('next-muscle-group')))
          .onPressed,
      isNull,
    );

    await tester.tap(find.byKey(const ValueKey('previous-muscle-group')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: selectedGroup, matching: find.text('Shoulders')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
