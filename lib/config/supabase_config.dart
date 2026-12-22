abstract final class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://oxgkahynfndgcnucapeq.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_hred5qeP5dryZy03WjBCxQ_Awfuu9k5',
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
