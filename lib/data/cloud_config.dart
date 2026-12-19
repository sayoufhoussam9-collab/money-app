/// Supabase settings, given at build time:
///   flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
/// Without them the app works offline only and hides the account screen.
class CloudConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get enabled => url.isNotEmpty && publishableKey.isNotEmpty;
}
