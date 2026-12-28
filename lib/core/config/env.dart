class Env {
  static const String supabaseUrl =
      'https://nkhwqsqqiuwpadurdfbs.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_gj2OELBnAJFI46KMgoYkNw_ry5eBt9x';
  static const String apiBaseUrl = 'http://127.0.0.1:8000';
  static const String googleWebClientId =
      '849061014931-7ea67gug0e74h02bohsp19uc63rfmgg2.apps.googleusercontent.com';

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}