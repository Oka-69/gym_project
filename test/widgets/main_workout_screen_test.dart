import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_project/widgets/rest_timer_controls.dart';

void main() {
  testWidgets('rest timer controls fit a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var addTimePressed = false;
    var skipPressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: RestTimerControls(
              exerciseName:
                  'A very long exercise name that should not overflow',
              timerText: '01:30',
              isDark: false,
              onAdd15Seconds: () => addTimePressed = true,
              onSkipRest: () => skipPressed = true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('+15s'), findsOneWidget);
    expect(find.text('Skip Rest'), findsOneWidget);

    await tester.tap(find.text('+15s'));
    await tester.tap(find.text('Skip Rest'));
    expect(addTimePressed, isTrue);
    expect(skipPressed, isTrue);
  });
}
