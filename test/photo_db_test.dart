import 'package:flutter_test/flutter_test.dart';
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
}
