// lib/features/auth/infrastructure/auth_repository.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/auth/infrastructure/auth_api.dart';
import 'package:marketplace_ops/features/auth/infrastructure/models/login_response.dart';
import 'package:marketplace_ops/features/auth/infrastructure/models/registration_result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class AuthRepository {
  AuthRepository(this._api, this._storage);

  final AuthApi _api;
  final FlutterSecureStorage _storage;

  static const _tokenKey = 'auth_token';
  static const _userNameKey = 'user_name';
  static const _userEmailKey = 'user_email';
  static const _userRoleKey = 'user_role';

  Future<({String token, String name, String email, AppRole role})> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.login(email: email, password: password);
    final payload = _unwrapPayload(data);
    final login = LoginResponse.fromJson(payload);

    if (login.token.isEmpty) {
      throw Exception(
        AppStrings.t('Giriş başarısız: Sunucu token döndürmedi.'),
      );
    }

    final mail = login.userEmail ?? '';
    final name = (login.userName ?? '').isNotEmpty
        ? login.userName!
        : _nameFromEmail(mail);
    final token = login.token;
    await _claimTeamInviteIfNeeded(suppressErrors: false);
    final role = await _resolveCurrentRole(fallbackRole: login.userRole);

    // secure storage’a yaz
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userNameKey, value: name);
    await _storage.write(key: _userEmailKey, value: mail);
    await _storage.write(key: _userRoleKey, value: role.name);

    return (token: token, name: name, email: mail, role: role);
  }

  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _api.register(
      name: name,
      email: email,
      password: password,
    );
    final payload = _unwrapPayload(data);
    final login = LoginResponse.fromJson(payload);
    final requiresEmailVerification = _parseRequiresEmailVerification(payload);
    final mail = (login.userEmail ?? email).trim().toLowerCase();
    final resolvedName = (login.userName ?? '').trim().isNotEmpty
        ? login.userName!.trim()
        : name.trim();

    if (requiresEmailVerification || login.token.isEmpty) {
      return RegistrationResult(
        email: mail,
        name: resolvedName,
        role: AppRoleX.fromString(login.userRole),
        requiresEmailVerification: true,
      );
    }

    await _claimTeamInviteIfNeeded(suppressErrors: false);
    final role = await _resolveCurrentRole(fallbackRole: login.userRole);

    await _storage.write(key: _tokenKey, value: login.token);
    await _storage.write(key: _userNameKey, value: resolvedName);
    await _storage.write(key: _userEmailKey, value: mail);
    await _storage.write(key: _userRoleKey, value: role.name);

    return RegistrationResult(
      token: login.token,
      email: mail,
      name: resolvedName,
      role: role,
      requiresEmailVerification: false,
    );
  }

  Map<String, dynamic> _unwrapPayload(dynamic data) {
    if (data is Map<String, dynamic>) {
      final inner = data['data'];
      if (inner is Map<String, dynamic>) return inner;
      return data;
    }
    throw Exception(AppStrings.t('Beklenmeyen login cevabı alındı.'));
  }

  String _nameFromEmail(String email) {
    if (email.contains('@')) {
      final local = email.split('@').first;
      if (local.isNotEmpty) return local;
    }
    return AppStrings.t('Kullanıcı');
  }

  bool _parseRequiresEmailVerification(Map<String, dynamic> payload) {
    final value = payload['requiresEmailVerification'];
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      return normalized == 'true' || normalized == '1' || normalized == 'yes';
    }
    return false;
  }

  Future<({String? token, String? name, String? email, AppRole role})>
  loadFromStorage() async {
    if (AppConfig.useSupabaseAuth) {
      final session = Supabase.instance.client.auth.currentSession;
      final user = Supabase.instance.client.auth.currentUser;

      if (session != null && user != null) {
        await _claimTeamInviteIfNeeded(suppressErrors: true);
        final email = user.email ?? '';
        final metadata = user.userMetadata ?? const <String, dynamic>{};
        final nameRaw =
            (metadata['name'] ??
                    metadata['full_name'] ??
                    metadata['display_name'] ??
                    metadata['username'])
                ?.toString();
        final name = (nameRaw != null && nameRaw.trim().isNotEmpty)
            ? nameRaw.trim()
            : _nameFromEmail(email);
        final role = await _resolveCurrentRole(
          fallbackRole:
              (metadata['role'] ??
                      metadata['app_role'] ??
                      metadata['user_role'])
                  ?.toString(),
        );

        await _storage.write(key: _tokenKey, value: session.accessToken);
        await _storage.write(key: _userNameKey, value: name);
        await _storage.write(key: _userEmailKey, value: email);
        await _storage.write(key: _userRoleKey, value: role.name);

        return (
          token: session.accessToken,
          name: name,
          email: email,
          role: role,
        );
      }

      // Güvenlik: Supabase modunda local'deki eski token'a güvenme.
      await _storage.deleteAll();
      return (token: null, name: null, email: null, role: AppRole.owner);
    }

    final token = await _storage.read(key: _tokenKey);
    final name = await _storage.read(key: _userNameKey);
    final email = await _storage.read(key: _userEmailKey);
    final roleRaw = await _storage.read(key: _userRoleKey);

    return (
      token: token,
      name: name,
      email: email,
      role: AppRoleX.fromString(roleRaw),
    );
  }

  Future<void> logout() async {
    if (AppConfig.useSupabaseAuth) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {
        // Supabase signOut başarısız olsa da local tokenlar temizlensin.
      }
    }

    await _storage.deleteAll();
  }

  Future<AppRole> _resolveCurrentRole({String? fallbackRole}) async {
    var resolvedRole = AppRoleX.fromString(fallbackRole);
    if (!AppConfig.useSupabaseAuth) {
      return resolvedRole;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return resolvedRole;
    }

    final metadata = user.userMetadata ?? const <String, dynamic>{};
    resolvedRole = AppRoleX.fromString(
      (metadata['role'] ?? metadata['app_role'] ?? metadata['user_role'])
              ?.toString() ??
          fallbackRole,
    );

    try {
      final row = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (row is Map<String, dynamic>) {
        return AppRoleX.fromString(
          row['role']?.toString() ??
              metadata['role']?.toString() ??
              fallbackRole,
        );
      }
    } catch (_) {
      // Profiles şeması role alanını henüz taşımadıysa metadata/default ile devam et.
    }

    return resolvedRole;
  }

  Future<void> _claimTeamInviteIfNeeded({required bool suppressErrors}) async {
    if (!AppConfig.useSupabaseAuth) return;
    try {
      await Supabase.instance.client.rpc('claim_team_invites');
    } on PostgrestException catch (e) {
      if (suppressErrors) {
        return;
      }
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {
        // Claim hatasinda oturum temizlenemese de hata kullanıcıya gösterilsin.
      }
      throw Exception(_friendlyTeamClaimMessage(e.message));
    } catch (e) {
      if (suppressErrors) {
        return;
      }
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {
        // Claim hatasinda oturum temizlenemese de hata kullanıcıya gösterilsin.
      }
      throw Exception(
        AppStrings.t('Ekip daveti uygulanamadı: ${e.toString()}'),
      );
    }
  }

  String _friendlyTeamClaimMessage(String raw) {
    final normalized = raw.toLowerCase();

    if (normalized.contains('baska bir ekipte veri uretti') ||
        normalized.contains('baska bir sirkette veri uretti')) {
      return AppStrings.t(
        'Bu hesap daha önce başka bir şirkete bağlanmış ve veri üretmiş. Yeni bir e-posta ile kayıt olun ya da bu hesabın eski verisini temizleyin.',
      );
    }

    if (normalized.contains('could not find the function') ||
        normalized.contains('function public.') ||
        normalized.contains('team_invites') ||
        normalized.contains('tenant_id') ||
        normalized.contains('result type') ||
        normalized.contains('structure of query')) {
      return AppStrings.t(
        'Ekip ve davet veritabanı güncellemesi eksik. supabase/migrations/20260312_team_roles.sql, supabase/migrations/20260312_team_shared_reads.sql, supabase/migrations/20260312_team_membership_repair.sql ve supabase/migrations/20260312_team_context_backfill.sql dosyalarını SQL Editor üzerinden çalıştırın.',
      );
    }

    if (raw.trim().isNotEmpty) {
      return raw;
    }

    return AppStrings.t('Ekip daveti uygulanamadı.');
  }
}
