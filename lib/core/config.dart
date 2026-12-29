/// Build-time configuration.
///
/// Pass values with `--dart-define-from-file=env.json` or individual
/// `--dart-define=KEY=value` flags. See README for the env.json shape.
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  static bool get hasGoogle => googleWebClientId.isNotEmpty;
  static bool get isConfigured => hasSupabase && hasGoogle;

  static const String calendarScope =
      'https://www.googleapis.com/auth/calendar.events';
  static const String imageBucket = 'note-images';

  /// GitHub repository whose latest release powers the in-app updater.
  /// Override with `--dart-define=UPDATE_REPO=owner/name` (or a full GitHub
  /// URL) when the app lives in a different repository.
  static const String updateRepo = String.fromEnvironment(
    'UPDATE_REPO',
    defaultValue: 'chrstbell/note',
  );
}
