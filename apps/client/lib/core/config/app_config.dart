/// HackMate application configuration.
///
/// Values are injected at compile time via `--dart-define` (CI) or fall back to
/// sensible defaults for local development. Never commit secrets here — the
/// Supabase anon key is public by design, but service-role keys and webhook
/// secrets must never appear in client code.
class AppConfig {
  /// Supabase project URL.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://qpyhxhqzpgrxecmxowsk.supabase.co',
  );

  /// Supabase anon (public) key. Safe to embed in the client; RLS enforces
  /// server-side authorization.
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  /// Google OAuth Web Client ID for Android Credential Manager (`serverClientId`)
  /// when exchanging an ID token with Supabase Auth.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  AppConfig._();

  /// Validates that required configuration values are present.
  ///
  /// Throws [StateError] with an actionable message when a required value is
  /// missing (empty). Call before initializing Supabase or starting Google
  /// sign-in so configuration problems surface at startup rather than deep in
  /// the auth flow.
  static void validate() {
    final missing = <String>[];
    if (supabasePublishableKey.isEmpty) {
      missing.add('SUPABASE_PUBLISHABLE_KEY');
    }
    if (googleWebClientId.isEmpty) {
      missing.add('GOOGLE_WEB_CLIENT_ID');
    }
    if (missing.isNotEmpty) {
      throw StateError(
        'Missing required configuration: ${missing.join(', ')}. '
        'Pass them via --dart-define (e.g. --dart-define=SUPABASE_PUBLISHABLE_KEY=...) '
        'or set them in your environment before building.',
      );
    }
  }
}
