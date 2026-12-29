/// App-wide constants.
///
/// STEP 1 of setup: paste your own Supabase project values below.
/// Dashboard -> Project Settings -> API:
///   - Project URL      -> supabaseUrl
///   - anon public key  -> supabaseAnonKey   (safe to ship in an app)
///
/// You can also pass them at build time instead of editing this file:
///   flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
class AppConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR_PROJECT_REF.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'YOUR_SUPABASE_ANON_KEY',
  );

  static const String appName = 'Daily News';

  /// The version the update check compares against the newest GitHub release.
  /// The build workflow passes it from pubspec.yaml, so it can never drift.
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.5.0',
  );

  /// True once both Supabase values have been filled in.
  static bool get isConfigured =>
      !supabaseUrl.contains('YOUR_PROJECT_REF') &&
      !supabaseAnonKey.contains('YOUR_SUPABASE_ANON_KEY');
}
