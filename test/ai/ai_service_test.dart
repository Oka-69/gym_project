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
        expect(jsonDecode(request.body), {'message': 'How many sets?'});
        return http.Response('{"reply":"Try three sets."}', 200);
      }),
    );
    addTearDown(service.close);

    expect(await service.sendMessage('  How many sets?  '), 'Try three sets.');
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

  test('sends a prompt to Gemini and returns the generated text', () async {
    final service = AIService(
      geminiApiKey: 'test-key',
      client: MockClient((request) async {
        expect(request.url.host, 'generativelanguage.googleapis.com');
        expect(request.headers['x-goog-api-key'], 'test-key');
        expect(jsonDecode(request.body), contains('system_instruction'));
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Start with three sets.'},
                  ],
                },
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(service.close);

    expect(
      await service.sendMessage('How many sets?'),
      'Start with three sets.',
    );
  });
}
