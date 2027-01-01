import 'package:flutter_test/flutter_test.dart';
import 'package:gym_project/models/workout_session.dart';
import 'package:gym_project/models/exercise.dart';
import 'package:gym_project/models/exercise_set.dart';
import 'package:gym_project/models/workout_day.dart';
import 'package:gym_project/photo_db.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('stores ordered Coach AI messages separately for each user', () async {
    final userId = 'coach-chat-${DateTime.now().microsecondsSinceEpoch}';
    final otherUserId = '$userId-other';

    addTearDown(() async {
      await PhotoDb.clearCoachMessagesForUser(userId);
      await PhotoDb.clearCoachMessagesForUser(otherUserId);
    });

    await PhotoDb.saveCoachMessage(
      userId: userId,
      sender: 'user',
      text: 'Which exercise is best?',
    );
    await PhotoDb.saveCoachMessage(
      userId: userId,
      sender: 'assistant',
      text: 'The squat is a strong choice.',
    );
    await PhotoDb.saveCoachMessage(
      userId: otherUserId,
      sender: 'user',
      text: 'A separate conversation.',
    );

    final messages = await PhotoDb.coachMessagesForUser(userId);
    expect(messages.map((message) => message.sender), ['user', 'assistant']);
    expect(messages.map((message) => message.text), [
      'Which exercise is best?',
      'The squat is a strong choice.',
    ]);

    await PhotoDb.clearCoachMessagesForUser(userId);
    expect(await PhotoDb.coachMessagesForUser(userId), isEmpty);
    expect(
      (await PhotoDb.coachMessagesForUser(otherUserId)).single.text,
      'A separate conversation.',
    );
  });

  test('stores completed workout history across app restarts', () async {
    final workoutName =
        'Persistence test ${DateTime.now().microsecondsSinceEpoch}';
    addTearDown(() => PhotoDb.clearWorkoutHistoryForName(workoutName));

    await PhotoDb.saveWorkoutSession(
      WorkoutSession(
        workoutName: workoutName,
        completedAt: DateTime(2026, 1, 2, 10, 30),
        duration: const Duration(minutes: 42, seconds: 15),
        exerciseResults: [
          WorkoutExerciseResult(
            exerciseName: 'Squat',
            sets: const [
              WorkoutSetResult(
                setNumber: 1,
                weight: 80,
                reps: 8,
                isCompleted: true,
              ),
              WorkoutSetResult(
                setNumber: 2,
                weight: null,
                reps: null,
                isCompleted: false,
              ),
            ],
          ),
        ],
      ),
    );

    final history = await PhotoDb.workoutHistory();
    final saved = history.singleWhere(
      (session) => session.workoutName == workoutName,
    );

    expect(saved.duration, const Duration(minutes: 42, seconds: 15));
    expect(saved.completedSets, 1);
    expect(saved.totalSets, 2);
    expect(saved.totalVolumeKg, 640);
    expect(saved.exerciseResults.single.exerciseName, 'Squat');
  });

  test('stores workout plans across app restarts', () async {
    final planName = 'Plan test ${DateTime.now().microsecondsSinceEpoch}';
    addTearDown(() async {
      await PhotoDb.saveWorkoutPlans([]);
    });

    await PhotoDb.saveWorkoutPlans([
      WorkoutDay(
        title: planName,
        subtitle: 'Custom Workout',
        exercises: [
          Exercise(
            name: 'Bench Press',
            targetMuscle: 'Chest',
            imageUrl: '',
            instructions: '',
            sets: [
              ExerciseSet(
                setNumber: 1,
                weight: 60,
                reps: 10,
                isCompleted: true,
              ),
            ],
          ),
        ],
      ),
    ]);

    final plans = await PhotoDb.workoutPlans();
    expect(plans, isNotNull);
    expect(plans!.single.title, planName);
    expect(plans.single.exercises.single.name, 'Bench Press');
    expect(plans.single.exercises.single.sets.single.weight, 60);
    expect(plans.single.exercises.single.sets.single.reps, 10);
  });
}
