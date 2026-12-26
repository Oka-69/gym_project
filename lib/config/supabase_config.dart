abstract final class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://jmibcjszynpbpwjfukbd.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_negLHz5wC7-YWu6rqBo8Fw_JR6DOtCM',
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
