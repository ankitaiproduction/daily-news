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
    defaultValue: 'https://lmczvvpyfrfwiuljarmy.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_vWgkET-gYxj2GRkj-2pxRw_TR7hoImH',
  );

  static const String appName = 'Daily News';
  static const String appVersion = '1.0.0';

  /// True once both Supabase values have been filled in.
  static bool get isConfigured =>
      !supabaseUrl.contains('YOUR_PROJECT_REF') &&
      !supabaseAnonKey.contains('YOUR_SUPABASE_ANON_KEY');
}
