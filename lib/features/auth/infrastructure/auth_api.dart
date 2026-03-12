import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:marketplace_ops/features/auth/infrastructure/models/login_request.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class AuthApi {
  final ApiClient _client;

  AuthApi(this._client);

  void _log(String message, [Object? data]) {
    final extra = data != null ? ': $data' : '';
    // Terminale okunabilir log at
    print('[AuthApi] $message$extra');
  }

  /// Eski kullanım: direkt email / password ile login
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    // Güvenlik: Supabase auth isteniyorsa mock'a düşmeyelim.
    if (AppConfig.useSupabaseAuth) {
      if (!AppConfig.isSupabaseConfigured) {
        throw Exception(
          'Supabase ayarları eksik. Uygulamayı '
          '--dart-define-from-file=env/supabase.local.json ile başlat.',
        );
      }
      return _loginWithSupabase(email: email, password: password);
    }

    // Mock/demo mod: backend'e gitmeden sahte cevap döner
    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 800));
      _log('Mock auth cevabı döndü', {'email': email});
      return {
        'token': 'mock-token-123',
        'user': {
          'id': 1,
          'name': 'Demo Kullanıcı',
          'email': email,
          'role': 'owner',
        },
      };
    }

    try {
      _log('Login isteği gönderiliyor', {
        'url': '${_client.dio.options.baseUrl}/auth/login',
        'email': email,
        'passwordLength': password.length,
      });

      // baseUrl zaten ApiClient içinde ayarlı:
      // Örn: http://192.168.1.116/api + /auth/login = tam URL
      final response = await _client.post(
        '/auth/login', // PHP tarafında endpoint farklıysa burayı değiştir
        data: {'email': email, 'password': password},
      );

      _log('Login yanıtı', {
        'status': response.statusCode,
        'data': response.data,
      });

      // PHP'den dönen cevap JSON map ise:
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _log('DioException yakalandı', {
        'status': e.response?.statusCode,
        'data': e.response?.data,
        'message': e.message,
      });

      final msg = e.response?.data is Map<String, dynamic>
          ? (e.response!.data['message']?.toString() ?? 'Giriş yapılamadı')
          : 'Giriş yapılamadı';

      throw Exception(msg);
    } catch (e) {
      _log('Beklenmeyen login hatası', e);
      throw Exception(AppStrings.t('Giriş yapılamadı: $e'));
    }
  }

  Future<Map<String, dynamic>> _loginWithSupabase({
    required String email,
    required String password,
  }) async {
    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final session = response.session;
      final user = response.user;

      if (session == null || user == null) {
        throw Exception(AppStrings.t('Supabase oturumu başlatılamadı.'));
      }

      final metadata = user.userMetadata ?? const <String, dynamic>{};
      final name =
          (metadata['name'] ??
                  metadata['full_name'] ??
                  metadata['display_name'] ??
                  metadata['username'])
              ?.toString();
      final role =
          (metadata['role'] ?? metadata['app_role'] ?? metadata['user_role'])
              ?.toString();

      return {
        'token': session.accessToken,
        'onboardingDone': true,
        'role': role ?? 'owner',
        'user': {
          'id': user.id,
          'name': (name != null && name.trim().isNotEmpty)
              ? name.trim()
              : _nameFromEmail(email),
          'email': user.email ?? email,
          'role': role ?? 'owner',
        },
      };
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(AppStrings.t('Supabase giriş hatası: $e'));
    }
  }

  String _nameFromEmail(String email) {
    if (email.contains('@')) {
      final local = email.split('@').first;
      if (local.isNotEmpty) return local;
    }
    return AppStrings.t('Kullanıcı');
  }

  /// Yeni kullanım: LoginRequest ile login
  ///
  /// Böylece üst tarafta:
  ///   final req = LoginRequest(email: ..., password: ...);
  ///   await authApi.loginWithRequest(req);
  Future<Map<String, dynamic>> loginWithRequest(LoginRequest request) {
    return login(email: request.email, password: request.password);
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (AppConfig.useSupabaseAuth) {
      if (!AppConfig.isSupabaseConfigured) {
        throw Exception(
          'Supabase ayarları eksik. Uygulamayı '
          '--dart-define-from-file=env/supabase.local.json ile başlat.',
        );
      }
      return _registerWithSupabase(
        name: name,
        email: email,
        password: password,
      );
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 800));
      return {
        'token': 'mock-signup-token-123',
        'requiresEmailVerification': false,
        'role': 'owner',
        'user': {
          'id': 1,
          'name': name.trim(),
          'email': email.trim().toLowerCase(),
          'role': 'owner',
        },
      };
    }

    try {
      final response = await _client.post(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim().toLowerCase(),
          'password': password,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      final msg = e.response?.data is Map<String, dynamic>
          ? (e.response!.data['message']?.toString() ?? 'Kayıt oluşturulamadı')
          : 'Kayıt oluşturulamadı';
      throw Exception(msg);
    } catch (e) {
      throw Exception(AppStrings.t('Kayıt oluşturulamadı: $e'));
    }
  }

  Future<Map<String, dynamic>> _registerWithSupabase({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final trimmedName = name.trim();
      final normalizedEmail = email.trim().toLowerCase();
      final signupGate = await _fetchSignupGate(normalizedEmail);
      final signupAllowed = signupGate['allowed'] == true;
      final bootstrapOwner = signupGate['bootstrap_owner'] == true;

      if (!signupAllowed) {
        throw Exception(
          AppStrings.t(
            'Bu e-posta için aktif ekip daveti yok. Yeni kullanıcıyı önce kurucu veya admin hesabından ekip ekranında davet et.',
          ),
        );
      }

      final response = await Supabase.instance.client.auth.signUp(
        email: normalizedEmail,
        password: password,
        emailRedirectTo: AppConfig.supabaseEmailRedirectUrl,
        data: {
          'name': trimmedName,
          'full_name': trimmedName,
          if (bootstrapOwner) 'role': 'owner',
        },
      );
      final session = response.session;
      final user = response.user;

      if (user == null) {
        throw Exception(AppStrings.t('Hesap oluşturulamadı.'));
      }

      final metadata = user.userMetadata ?? const <String, dynamic>{};
      final role =
          (metadata['role'] ?? metadata['app_role'] ?? metadata['user_role'])
              ?.toString();

      return {
        'token': session?.accessToken ?? '',
        'requiresEmailVerification': session == null,
        'role': role ?? (bootstrapOwner ? 'owner' : 'viewer'),
        'user': {
          'id': user.id,
          'name': trimmedName.isNotEmpty ? trimmedName : _nameFromEmail(email),
          'email': user.email ?? normalizedEmail,
          'role': role ?? (bootstrapOwner ? 'owner' : 'viewer'),
        },
      };
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kayıt hatası: $e'));
    }
  }

  Future<Map<String, dynamic>> _fetchSignupGate(String normalizedEmail) async {
    try {
      final result = await Supabase.instance.client.rpc(
        'get_signup_gate',
        params: {'target_email': normalizedEmail},
      );

      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }

      throw Exception(
        AppStrings.t(
          'Kayıt izni doğrulanamadı. Sunucu beklenen cevabı vermedi.',
        ),
      );
    } on PostgrestException catch (e) {
      final normalized = e.message.toLowerCase();
      if (normalized.contains('could not find the function') ||
          normalized.contains('function public.get_signup_gate')) {
        throw Exception(
          AppStrings.t(
            'Kayıt güvenlik akışı veritabanında henüz hazır değil. supabase/migrations/20260312_auth_signup_guard.sql dosyasını çalıştır.',
          ),
        );
      }
      throw Exception(e.message);
    }
  }
}
