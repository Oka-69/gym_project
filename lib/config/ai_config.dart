import 'supabase_config.dart';

abstract final class AIConfig {
  static const backendUrl = String.fromEnvironment('AI_BACKEND_URL');
  static const geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  static Uri? get backendEndpoint {
    if (backendUrl.isNotEmpty) {
      final uri = Uri.tryParse(backendUrl);
      if (uri == null ||
          !uri.hasAuthority ||
          (uri.scheme != 'https' && uri.scheme != 'http')) {
        return null;
      }

      return uri;
    }

    if (!SupabaseConfig.isConfigured) return null;

    return Uri.parse('${SupabaseConfig.url}/functions/v1/coach-ai');
  }

  static bool get isConfigured =>
      backendEndpoint != null || geminiApiKey.isNotEmpty;
}
