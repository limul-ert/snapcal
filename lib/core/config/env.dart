class Env {
  static const String supabaseUrl =
      'https://nkhwqsqqiuwpadurdfbs.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_gj2OELBnAJFI46KMgoYkNw_ry5eBt9x';
  static const String apiBaseUrl = 'http://127.0.0.1:8000';

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}