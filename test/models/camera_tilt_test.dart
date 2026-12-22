import 'package:flutter_test/flutter_test.dart';
import 'package:gym_project/camera_screen.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  final timestamp = DateTime(2026);

  test('portrait upright orientation is considered level', () {
    expect(isCameraLevel(AccelerometerEvent(0, 9.81, 0, timestamp)), isTrue);
    expect(isCameraLevel(AccelerometerEvent(0, -9.81, 0, timestamp)), isTrue);
  });

  test('tilted or flat orientation is not considered level', () {
    expect(isCameraLevel(AccelerometerEvent(2, 9.0, 0, timestamp)), isFalse);
    expect(isCameraLevel(AccelerometerEvent(0, 0, 9.81, timestamp)), isFalse);
  });
}
