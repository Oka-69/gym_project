
import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  final String functionUrl;
  final String supabaseAnonKey;

  AIService({
    required this.functionUrl,
    required this.supabaseAnonKey,
  });

  Future<String> sendMessage(String message) async {
    final response = await http.post(
      Uri.parse(functionUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $supabaseAnonKey',
        'apikey': supabaseAnonKey,
      },
      body: jsonEncode({
        'message': message,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to get AI response: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    return data['reply'] as String;
  }
}
