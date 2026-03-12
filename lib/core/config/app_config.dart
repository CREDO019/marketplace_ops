class AppConfig {
  // Canli servisler public paylasim icin varsayilan olarak kapali tutulur.
  static const prodApiBaseUrl = String.fromEnvironment(
    'PROD_API_BASE_URL',
    defaultValue: '',
  );
  static const localApiBaseUrl = String.fromEnvironment(
    'LOCAL_API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/',
  );

  // `--dart-define=USE_LOCAL_API=true` ile lokali açıp kapatabiliriz
  static const useLocalApi = bool.fromEnvironment(
    'USE_LOCAL_API',
    defaultValue: false,
  );

  // Aktif API adresi
  static String get apiBaseUrl =>
      useLocalApi ? localApiBaseUrl : prodApiBaseUrl;

  // Supabase ayarları (`--dart-define` ile set edilir)
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );
  static const useSupabaseAuth = bool.fromEnvironment(
    'USE_SUPABASE_AUTH',
    defaultValue: false,
  );
  static const supabaseEmailRedirectUrl = String.fromEnvironment(
    'SUPABASE_EMAIL_REDIRECT_URL',
    defaultValue: 'marketplaceops://auth-callback',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get shouldUseSupabaseAuth =>
      useSupabaseAuth && isSupabaseConfigured;

  // Mock veri modu yalnızca bilinçli açılmalıdır.
  static const useMockAuth = bool.fromEnvironment(
    'USE_MOCK_AUTH',
    defaultValue: true,
  );

  // İleride başka flag’ler de ekleyebiliriz
}
