import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_project/ai/ai_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const endpoint = 'https://example.test/coach';

  test('sends a message and returns the backend reply', () async {
    final service = AIService(
      endpoint: Uri.parse(endpoint),
      client: MockClient((request) async {
        expect(request.url.toString(), endpoint);
        expect(request.headers['content-type'], 'application/json');
        expect(jsonDecode(request.body), {
          'message': 'How many sets?',
          'history': [],
        });
        return http.Response('{"reply":"Try three sets."}', 200);
      }),
    );
    addTearDown(service.close);

    expect(await service.sendMessage('  How many sets?  '), 'Try three sets.');
  });

  test(
    'sends prior turns and the latest message without duplication',
    () async {
      final service = AIService(
        endpoint: Uri.parse(endpoint),
        client: MockClient((request) async {
          expect(jsonDecode(request.body), {
            'message': 'Which one is best?',
            'history': [
              {'role': 'user', 'text': 'Recommend a chest exercise.'},
              {'role': 'model', 'text': 'Try an incline dumbbell press.'},
            ],
          });
          return http.Response('{"reply":"The incline press."}', 200);
        }),
      );
      addTearDown(service.close);

      final reply = await service.sendMessage(
        'Which one is best?',
        history: const [
          AIChatMessage(
            role: AIChatRole.user,
            text: 'Recommend a chest exercise.',
          ),
          AIChatMessage(
            role: AIChatRole.model,
            text: 'Try an incline dumbbell press.',
          ),
        ],
      );

      expect(reply, 'The incline press.');
    },
  );

  test('limits history and removes a duplicate latest user message', () async {
    final service = AIService(
      endpoint: Uri.parse(endpoint),
      client: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final history = body['history'] as List<dynamic>;
        expect(body['message'], 'Latest question');
        expect(history.length, lessThanOrEqualTo(AIService.maxHistoryMessages));
        expect(
          history.cast<Map<String, dynamic>>().fold<int>(
            0,
            (total, entry) => total + (entry['text'] as String).length,
          ),
          lessThanOrEqualTo(AIService.maxHistoryCharacters),
        );
        expect(
          history.any(
            (entry) =>
                entry['role'] == 'user' && entry['text'] == 'Latest question',
          ),
          isFalse,
        );
        return http.Response('{"reply":"Answer"}', 200);
      }),
    );
    addTearDown(service.close);

    final history = <AIChatMessage>[
      for (var index = 0; index < 25; index++)
        AIChatMessage(
          role: index.isEven ? AIChatRole.user : AIChatRole.model,
          text: 'Earlier message $index ${List.filled(1000, 'x').join()}',
        ),
      const AIChatMessage(role: AIChatRole.user, text: 'Latest question'),
    ];

    await service.sendMessage('Latest question', history: history);
  });

  test('adds authenticated Supabase headers for a backend request', () async {
    final service = AIService(
      endpoint: Uri.parse(endpoint),
      headersProvider: () => {
        'apikey': 'public-key',
        'Authorization': 'Bearer user-session-token',
      },
      client: MockClient((request) async {
        expect(request.headers['apikey'], 'public-key');
        expect(request.headers['authorization'], 'Bearer user-session-token');
        return http.Response('{"reply":"Try three sets."}', 200);
      }),
    );
    addTearDown(service.close);

    expect(await service.sendMessage('How many sets?'), 'Try three sets.');
  });

  test('does not include backend error details in surfaced errors', () async {
    final service = AIService(
      endpoint: Uri.parse(endpoint),
      client: MockClient(
        (_) async => http.Response('private backend detail', 500),
      ),
    );
    addTearDown(service.close);

    await expectLater(
      service.sendMessage('Hello'),
      throwsA(
        isA<AIServiceException>().having(
          (error) => error.message,
          'message',
          'The AI request returned status 500.',
        ),
      ),
    );
  });

  test('rejects invalid backend response shapes', () async {
    final service = AIService(
      endpoint: Uri.parse(endpoint),
      client: MockClient(
        (_) async => http.Response('{"text":"not a reply"}', 200),
      ),
    );
    addTearDown(service.close);

    await expectLater(
      service.sendMessage('Hello'),
      throwsA(isA<AIServiceException>()),
    );
  });

  test('requires a configured backend', () async {
    final service = AIService();
    addTearDown(service.close);

    await expectLater(
      service.sendMessage('Hello'),
      throwsA(isA<AIServiceException>()),
    );
  });
}
