import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_project/compare_screen.dart';
import 'package:gym_project/photo_db.dart';

void main() {
  testWidgets('comparison photos fit in a landscape viewport', (tester) async {
    tester.view.physicalSize = const Size(700, 350);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final before = ProgressPhoto(
      path: 'missing-before.jpg',
      date: DateTime(2026, 1, 1),
    );
    final after = ProgressPhoto(
      path: 'missing-after.jpg',
      date: DateTime(2026, 6, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CompareScreen(before: before, after: after),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Before'), findsOneWidget);
    expect(find.text('After'), findsOneWidget);
  });
}
