import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class AIService {
  static const maxMessageLength = 4000;
  static final _geminiEndpoint = Uri.https(
    'generativelanguage.googleapis.com',
    '/v1beta/models/gemini-2.5-flash:generateContent',
  );

  final Uri? endpoint;
  final String geminiApiKey;
  final Map<String, String> Function()? headersProvider;
  final http.Client _client;

  AIService({
    this.endpoint,
    this.geminiApiKey = '',
    this.headersProvider,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<String> sendMessage(String message) async {
    final configuredEndpoint = endpoint;
    final useDirectGemini = configuredEndpoint == null;
    if (useDirectGemini && geminiApiKey.isEmpty) {
      throw const AIServiceException('AI provider is not configured.');
    }
    if (message.trim().isEmpty || message.length > maxMessageLength) {
      throw const AIServiceException('Message is empty or too long.');
    }

    final requestBody = useDirectGemini
        ? {
            'system_instruction': {
              'parts': [
                {
                  'text':
                      'You are LiftIQ Coach, a supportive fitness assistant. '
                      'Give practical general exercise guidance and encourage '
                      'safe technique. Do not diagnose injuries or medical '
                      'conditions. For pain, injury, or medical concerns, '
                      'advise the user to consult a qualified professional.',
                },
              ],
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': message.trim()},
                ],
              },
            ],
            'generationConfig': {'maxOutputTokens': 700, 'temperature': 0.7},
          }
        : {'message': message.trim()};
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (useDirectGemini) {
      headers['x-goog-api-key'] = geminiApiKey;
    } else {
      headers.addAll(headersProvider?.call() ?? const {});
    }

    final http.Response response;
    try {
      response = await _client
          .post(
            configuredEndpoint ?? _geminiEndpoint,
            headers: headers,
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 45));
    } on http.ClientException {
      throw const AIServiceException('Could not reach the AI backend.');
    } on TimeoutException {
      throw const AIServiceException('The AI backend request timed out.');
    }

    if (response.statusCode != 200) {
      throw AIServiceException(
        'The AI request returned status ${response.statusCode}.',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const AIServiceException('The AI backend returned invalid JSON.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const AIServiceException(
        'The AI provider returned an invalid response.',
      );
    }

    final reply = useDirectGemini
        ? _geminiReply(decoded)
        : decoded['reply'] is String
        ? decoded['reply'] as String
        : null;
    if (reply == null || reply.trim().isEmpty) {
      throw const AIServiceException('The AI provider returned no reply.');
    }

    return reply.trim();
  }

  String? _geminiReply(Map<String, dynamic> response) {
    final candidates = response['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;

    final firstCandidate = candidates.first;
    if (firstCandidate is! Map<String, dynamic>) return null;
    final content = firstCandidate['content'];
    if (content is! Map<String, dynamic>) return null;
    final parts = content['parts'];
    if (parts is! List) return null;

    return parts
        .whereType<Map<String, dynamic>>()
        .map((part) => part['text'])
        .whereType<String>()
        .join()
        .trim();
  }

  void close() {
    _client.close();
  }
}

class AIServiceException implements Exception {
  final String message;

  const AIServiceException(this.message);

  @override
  String toString() => message;
}
