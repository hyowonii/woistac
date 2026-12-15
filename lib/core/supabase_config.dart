/// Supabase connection settings, passed at build time so they stay out of
/// git:
///
/// ```bash
/// flutter run --dart-define-from-file=supabase.env.json
/// ```
///
/// See `supabase.env.example.json`. Without them the app runs on the
/// built-in sample places.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
