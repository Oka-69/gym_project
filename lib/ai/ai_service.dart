import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

enum AIChatRole { user, model }

class AIChatMessage {
  final AIChatRole role;
  final String text;

  const AIChatMessage({required this.role, required this.text});
}

class AIService {
  static const maxMessageLength = 4000;
  static const maxHistoryMessages = 19;
  static const maxHistoryCharacters = 12000;

  final Uri? endpoint;
  final Map<String, String> Function()? headersProvider;
  final http.Client _client;

  AIService({this.endpoint, this.headersProvider, http.Client? client})
    : _client = client ?? http.Client();

  Future<String> sendMessage(
    String message, {
    List<AIChatMessage> history = const [],
  }) async {
    final configuredEndpoint = endpoint;
    if (configuredEndpoint == null) {
      throw const AIServiceException('AI backend is not configured.');
    }
    final latestMessage = message.trim();
    if (latestMessage.isEmpty || latestMessage.length > maxMessageLength) {
      throw const AIServiceException('Message is empty or too long.');
    }

    final requestBody = {
      'message': latestMessage,
      'history': _limitedHistory(
        history,
        latestMessage,
      ).map((entry) => {'role': entry.role.name, 'text': entry.text}).toList(),
    };
    final headers = <String, String>{'Content-Type': 'application/json'};
    headers.addAll(headersProvider?.call() ?? const {});

    final http.Response response;
    try {
      response = await _client
          .post(
            configuredEndpoint,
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

    final reply = decoded['reply'] is String
        ? decoded['reply'] as String
        : null;
    if (reply == null || reply.trim().isEmpty) {
      throw const AIServiceException('The AI provider returned no reply.');
    }

    return reply.trim();
  }

  List<AIChatMessage> _limitedHistory(
    List<AIChatMessage> history,
    String latestMessage,
  ) {
    final normalized = <AIChatMessage>[];
    for (final entry in history) {
      final text = entry.text.trim();
      if (text.isEmpty) continue;
      normalized.add(
        AIChatMessage(
          role: entry.role,
          text: text.length <= maxMessageLength
              ? text
              : text.substring(0, maxMessageLength),
        ),
      );
    }

    if (normalized.isNotEmpty &&
        normalized.last.role == AIChatRole.user &&
        normalized.last.text == latestMessage) {
      normalized.removeLast();
    }

    final firstRecentIndex = normalized.length > maxHistoryMessages
        ? normalized.length - maxHistoryMessages
        : 0;
    final recent = normalized.sublist(firstRecentIndex);
    final selected = <AIChatMessage>[];
    var characterCount = 0;
    for (var index = recent.length - 1; index >= 0; index--) {
      final entry = recent[index];
      if (characterCount + entry.text.length > maxHistoryCharacters) break;
      selected.add(entry);
      characterCount += entry.text.length;
    }

    final limited = selected.reversed.toList();
    if (limited.isNotEmpty && limited.first.role == AIChatRole.model) {
      limited.removeAt(0);
    }
    return limited;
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
