import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/app_preferences.dart';
import 'models/company_settings.dart';
import 'models/e_invoice_type.dart';
import 'models/notification_settings.dart';
import 'models/security_preferences.dart';
import 'models/team_member.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class SettingsRepository {
  final ApiClient _client;
  static const _storage = FlutterSecureStorage();
  static const _appPreferencesKey = 'settings.app_preferences';
  static const _securityPreferencesKey = 'settings.security_preferences';
  static final List<TeamMember> _mockTeamMembers = <TeamMember>[
    TeamMember(
      entityId: 'owner-member',
      memberId: 'owner-member',
      email: 'owner@demo.com',
      fullName: 'Kurucu Kullanıcı',
      role: AppRole.owner,
      status: TeamMemberStatus.active,
      isCurrentUser: true,
      createdAt: DateTime(2026, 1, 2, 10, 30),
    ),
    TeamMember(
      entityId: 'manager-member',
      memberId: 'manager-member',
      email: 'ops.manager@demo.com',
      fullName: 'Operasyon Müdürü',
      role: AppRole.manager,
      status: TeamMemberStatus.active,
      isCurrentUser: false,
      createdAt: DateTime(2026, 1, 3, 9, 0),
    ),
    TeamMember(
      entityId: 'invite-member',
      email: 'operator@demo.com',
      fullName: 'Bekleyen Davet',
      role: AppRole.operator,
      status: TeamMemberStatus.pending,
      isCurrentUser: false,
      createdAt: DateTime(2026, 1, 5, 14, 0),
    ),
  ];

  SettingsRepository(this._client);

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  /// Listeleme (GET /companies) - ilk sayfa
  Future<List<CompanySettings>> fetchCompanies({int page = 1}) async {
    if (_useSupabase) {
      final single = await _fetchCompanySettingsFromSupabase();
      return [single];
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 400));
      return [CompanySettings.initialDemo()];
    }

    try {
      final response = await _tryGet([
        '/companies?page=$page',
        '/settings/company?page=$page',
        '/company-settings?page=$page',
        '/company?page=$page',
      ]);

      final data = _unwrapList(response.data);
      return data.map(CompanySettings.fromJson).toList();
    } on DioException catch (e) {
      final msg = _friendlyMessage(e, fallback: 'Şirket listesi alınamadı.');
      throw Exception(msg);
    }
  }

  /// Ayarlar ekranı için ilk şirket (veya demo)
  Future<CompanySettings> fetchCompanySettings() async {
    if (_useSupabase) {
      return _fetchCompanySettingsFromSupabase();
    }

    final list = await fetchCompanies(page: 1);
    if (list.isEmpty) {
      return CompanySettings.empty();
    }
    return list.first;
  }

  /// Tek şirket (GET /companies/{id})
  Future<CompanySettings> fetchCompany(int id) async {
    if (_useSupabase) {
      final settings = await _fetchCompanySettingsFromSupabase();
      if (settings.id == id) return settings;
      throw Exception(AppStrings.t('Firma kaydı bulunamadı.'));
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 200));
      return CompanySettings.initialDemo().copyWith(id: id);
    }

    try {
      final response = await _tryGet([
        '/companies/$id',
        '/settings/company/$id',
        '/company-settings/$id',
        '/company/$id',
      ]);
      return CompanySettings.fromJson(_unwrap(response.data));
    } on DioException catch (e) {
      final msg = _friendlyMessage(e, fallback: 'Şirket detayı alınamadı.');
      throw Exception(msg);
    }
  }

  /// Oluşturma/Güncelleme (POST / PUT)
  Future<CompanySettings> saveCompanySettings(CompanySettings settings) async {
    if (_useSupabase) {
      return _saveCompanySettingsToSupabase(settings);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 600));
      return settings.copyWith(id: settings.id ?? 1);
    }

    try {
      final hasId = (settings.id ?? 0) > 0;
      final body = settings.toJson();

      if (hasId) {
        final response = await _tryPut([
          '/companies/${settings.id}',
          '/company-settings/${settings.id}',
          '/settings/company/${settings.id}',
          '/company/${settings.id}',
        ], body);
        return CompanySettings.fromJson(_unwrap(response.data));
      } else {
        final response = await _tryPost([
          '/companies',
          '/company-settings',
          '/settings/company',
          '/company',
        ], body);
        return CompanySettings.fromJson(_unwrap(response.data));
      }
    } on DioException catch (e) {
      final msg = _friendlyMessage(
        e,
        fallback: 'Firma ayarları kaydedilemedi.',
      );
      throw Exception(msg);
    }
  }

  /// Silme (DELETE /companies/{id})
  Future<void> deleteCompany(int id) async {
    if (_useSupabase) {
      await _deleteCompanySettingsFromSupabase(id);
      return;
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 200));
      return;
    }

    try {
      await _tryDelete([
        '/companies/$id',
        '/company-settings/$id',
        '/settings/company/$id',
        '/company/$id',
      ]);
    } on DioException catch (e) {
      final msg = _friendlyMessage(e, fallback: 'Şirket silinemedi.');
      throw Exception(msg);
    }
  }

  Future<NotificationSettings> fetchNotificationSettings() async {
    if (_useSupabase) {
      return _fetchNotificationSettingsFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 250));
      return NotificationSettings.defaults();
    }

    try {
      final response = await _tryGet([
        '/settings/notifications',
        '/notification-settings',
        '/notifications/settings',
      ]);
      return NotificationSettings.fromJson(_unwrap(response.data));
    } on DioException catch (e) {
      final msg = _friendlyMessage(e, fallback: 'Bildirim ayarları alınamadı.');
      throw Exception(msg);
    }
  }

  Future<NotificationSettings> saveNotificationSettings(
    NotificationSettings settings,
  ) async {
    if (_useSupabase) {
      return _saveNotificationSettingsToSupabase(settings);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 300));
      return settings;
    }

    try {
      final response = await _tryPut([
        '/settings/notifications',
        '/notification-settings',
        '/notifications/settings',
      ], settings.toJson());
      return NotificationSettings.fromJson(_unwrap(response.data));
    } on DioException catch (e) {
      final msg = _friendlyMessage(
        e,
        fallback: 'Bildirim ayarları kaydedilemedi.',
      );
      throw Exception(msg);
    }
  }

  Future<AppPreferences> fetchAppPreferences() async {
    try {
      final raw = await _storage.read(key: _appPreferencesKey);
      if (raw == null || raw.isEmpty) {
        return AppPreferences.defaults();
      }
      return AppPreferences.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return AppPreferences.defaults();
    }
  }

  Future<AppPreferences> saveAppPreferences(AppPreferences preferences) async {
    await _storage.write(
      key: _appPreferencesKey,
      value: jsonEncode(preferences.toJson()),
    );
    return preferences;
  }

  Future<SecurityPreferences> fetchSecurityPreferences() async {
    try {
      final raw = await _storage.read(key: _securityPreferencesKey);
      if (raw == null || raw.isEmpty) {
        return SecurityPreferences.defaults();
      }
      return SecurityPreferences.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return SecurityPreferences.defaults();
    }
  }

  Future<SecurityPreferences> saveSecurityPreferences(
    SecurityPreferences preferences,
  ) async {
    await _storage.write(
      key: _securityPreferencesKey,
      value: jsonEncode(preferences.toJson()),
    );
    return preferences;
  }

  Future<List<TeamMember>> fetchTeamMembers() async {
    if (_useSupabase) {
      return _fetchTeamMembersFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 250));
      return List<TeamMember>.from(_mockTeamMembers);
    }

    return const [];
  }

  Future<TeamMember> inviteTeamMember({
    required String email,
    required AppRole role,
  }) async {
    if (_useSupabase) {
      return _inviteTeamMemberInSupabase(email: email, role: role);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 250));
      final member = TeamMember(
        entityId: 'invite-${DateTime.now().millisecondsSinceEpoch}',
        email: email.trim().toLowerCase(),
        fullName: email.trim().split('@').first,
        role: role,
        status: TeamMemberStatus.pending,
        isCurrentUser: false,
        createdAt: DateTime.now(),
      );
      _mockTeamMembers.removeWhere(
        (item) =>
            item.isPending &&
            item.email.toLowerCase() == member.email.toLowerCase(),
      );
      _mockTeamMembers.add(member);
      return member;
    }

    throw Exception(AppStrings.t('Ekip daveti bu kurulumda desteklenmiyor.'));
  }

  Future<void> updateTeamMemberRole({
    required String memberId,
    required AppRole role,
  }) async {
    if (_useSupabase) {
      await _updateTeamMemberRoleInSupabase(memberId: memberId, role: role);
      return;
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 250));
      final index = _mockTeamMembers.indexWhere(
        (item) => item.memberId == memberId,
      );
      if (index < 0) {
        throw Exception(AppStrings.t('Üye bulunamadı.'));
      }
      final current = _mockTeamMembers[index];
      _mockTeamMembers[index] = TeamMember(
        entityId: current.entityId,
        memberId: current.memberId,
        email: current.email,
        fullName: current.fullName,
        role: role,
        status: current.status,
        isCurrentUser: current.isCurrentUser,
        createdAt: current.createdAt,
      );
      return;
    }

    throw Exception(
      AppStrings.t('Rol güncelleme bu kurulumda desteklenmiyor.'),
    );
  }

  Future<void> revokeTeamInvite(String inviteId) async {
    if (_useSupabase) {
      await _revokeTeamInviteInSupabase(inviteId);
      return;
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 250));
      _mockTeamMembers.removeWhere((item) => item.entityId == inviteId);
      return;
    }

    throw Exception(AppStrings.t('Davet iptali bu kurulumda desteklenmiyor.'));
  }

  Future<void> claimTeamInvitesForCurrentUser() async {
    if (!_useSupabase) return;

    try {
      await Supabase.instance.client.rpc('claim_team_invites');
    } on PostgrestException catch (e) {
      throw Exception(AppStrings.t('Ekip daveti işlenemedi: ${e.message}'));
    } catch (e) {
      throw Exception(AppStrings.t('Ekip daveti işlenemedi: $e'));
    }
  }

  Future<CompanySettings> _fetchCompanySettingsFromSupabase() async {
    try {
      final row = _extractSupabaseRow(
        await Supabase.instance.client.rpc('get_team_company_settings'),
      );

      if (row == null) {
        final ownRow = await _fetchOwnCompanySettingsFromSupabase();
        return ownRow == null
            ? CompanySettings.empty()
            : _companyFromSupabaseRow(ownRow);
      }

      return _companyFromSupabaseRow(row);
    } on PostgrestException catch (e) {
      if (e.message.contains('get_team_company_settings')) {
        final ownRow = await _fetchOwnCompanySettingsFromSupabase();
        return ownRow == null
            ? CompanySettings.empty()
            : _companyFromSupabaseRow(ownRow);
      }
      throw Exception(
        AppStrings.t('Supabase firma ayarları alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase firma ayarları alınamadı: $e'));
    }
  }

  Future<Map<String, dynamic>?> _fetchOwnCompanySettingsFromSupabase() async {
    final userId = _requireUserId();
    final row = await Supabase.instance.client
        .from('company_settings')
        .select()
        .eq('user_id', userId)
        .maybeSingle();

    if (row == null) return null;
    return Map<String, dynamic>.from(row);
  }

  Map<String, dynamic>? _extractSupabaseRow(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    if (value is List && value.isNotEmpty && value.first is Map) {
      return Map<String, dynamic>.from(value.first as Map);
    }
    return null;
  }

  Future<CompanySettings> _saveCompanySettingsToSupabase(
    CompanySettings settings,
  ) async {
    try {
      final userId = _requireUserId();
      int? tenantId = settings.tenantId;

      if (settings.companyName.trim().isNotEmpty) {
        final result = await Supabase.instance.client.rpc(
          'ensure_current_team_context',
          params: {'input_company_name': settings.companyName.trim()},
        );
        tenantId = _asInt(result) ?? tenantId;
      }

      final row = await Supabase.instance.client
          .from('company_settings')
          .upsert({
            'user_id': userId,
            'tenant_id': tenantId,
            'company_name': settings.companyName,
            'tax_number': settings.taxNumber,
            'tax_office': settings.taxOffice,
            'address': settings.address,
            'city': settings.city,
            'country': settings.country,
            'e_invoice_type': _eInvoiceTypeToDb(settings.eInvoiceType),
            'einvoice_provider': settings.einvoiceProvider,
            'auto_invoice_for_marketplace_orders':
                settings.autoInvoiceForMarketplaceOrders,
          }, onConflict: 'user_id')
          .select()
          .single();

      return _companyFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase firma ayarları kaydedilemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase firma ayarları kaydedilemedi: $e'),
      );
    }
  }

  Future<void> _deleteCompanySettingsFromSupabase(int id) async {
    try {
      final userId = _requireUserId();
      final query = Supabase.instance.client
          .from('company_settings')
          .delete()
          .eq('user_id', userId);

      if (id > 0) {
        await query.eq('id', id);
      } else {
        await query;
      }
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase firma ayarları silinemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase firma ayarları silinemedi: $e'));
    }
  }

  Future<NotificationSettings> _fetchNotificationSettingsFromSupabase() async {
    try {
      final userId = _requireUserId();
      final row = await Supabase.instance.client
          .from('notification_settings')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (row == null) {
        return NotificationSettings.defaults();
      }

      return NotificationSettings.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase bildirim ayarları alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase bildirim ayarları alınamadı: $e'));
    }
  }

  Future<NotificationSettings> _saveNotificationSettingsToSupabase(
    NotificationSettings settings,
  ) async {
    try {
      final userId = _requireUserId();

      final row = await Supabase.instance.client
          .from('notification_settings')
          .upsert({
            'user_id': userId,
            'push_notifications': settings.pushNotifications,
            'email_notifications': settings.emailNotifications,
            'new_orders': settings.newOrders,
            'order_status_change': settings.orderStatusChange,
            'order_cancellation': settings.orderCancellation,
            'low_stock': settings.lowStock,
            'out_of_stock': settings.outOfStock,
            'stock_updates': settings.stockUpdates,
            'new_payments': settings.newPayments,
            'invoice_reminders': settings.invoiceReminders,
            'daily_reports': settings.dailyReports,
            'system_updates': settings.systemUpdates,
            'security_alerts': settings.securityAlerts,
            'marketing_emails': settings.marketingEmails,
          }, onConflict: 'user_id')
          .select()
          .single();

      return NotificationSettings.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase bildirim ayarları kaydedilemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase bildirim ayarları kaydedilemedi: $e'),
      );
    }
  }

  Future<List<TeamMember>> _fetchTeamMembersFromSupabase() async {
    try {
      final rows = await Supabase.instance.client.rpc('get_team_members');
      if (rows is! List) return const [];
      return rows
          .whereType<Map>()
          .map((row) => TeamMember.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false);
    } on PostgrestException catch (e) {
      throw Exception(
        _friendlyTeamMessage(e.message, fallback: 'Ekip üyeleri alınamadı.'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Ekip üyeleri alınamadı: $e'));
    }
  }

  Future<TeamMember> _inviteTeamMemberInSupabase({
    required String email,
    required AppRole role,
  }) async {
    try {
      final row = await Supabase.instance.client.rpc(
        'create_team_invite',
        params: {
          'target_email': email.trim().toLowerCase(),
          'target_role': role.name,
        },
      );

      if (row is Map) {
        return TeamMember.fromJson(Map<String, dynamic>.from(row));
      }

      if (row is List && row.isNotEmpty && row.first is Map) {
        return TeamMember.fromJson(Map<String, dynamic>.from(row.first as Map));
      }

      throw Exception(AppStrings.t('Supabase davet cevabı alınamadı.'));
    } on PostgrestException catch (e) {
      throw Exception(
        _friendlyTeamMessage(e.message, fallback: 'Üye daveti oluşturulamadı.'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Üye daveti oluşturulamadı: $e'));
    }
  }

  Future<void> _updateTeamMemberRoleInSupabase({
    required String memberId,
    required AppRole role,
  }) async {
    try {
      await Supabase.instance.client.rpc(
        'set_team_member_role',
        params: {'target_member_id': memberId, 'target_role': role.name},
      );
    } on PostgrestException catch (e) {
      throw Exception(
        _friendlyTeamMessage(e.message, fallback: 'Rol güncellenemedi.'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Rol güncellenemedi: $e'));
    }
  }

  Future<void> _revokeTeamInviteInSupabase(String inviteId) async {
    try {
      await Supabase.instance.client.rpc(
        'revoke_team_invite',
        params: {'target_invite_id': inviteId},
      );
    } on PostgrestException catch (e) {
      throw Exception(
        _friendlyTeamMessage(e.message, fallback: 'Davet iptal edilemedi.'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Davet iptal edilemedi: $e'));
    }
  }

  CompanySettings _companyFromSupabaseRow(Map<String, dynamic> row) {
    final normalized = <String, dynamic>{
      'id': _asInt(row['id']),
      'tenant_id': _asInt(row['tenant_id']),
      'company_name': row['company_name'],
      'tax_number': row['tax_number'],
      'tax_office': row['tax_office'],
      'address': row['address'],
      'city': row['city'],
      'country': row['country'],
      'e_invoice_type': row['e_invoice_type'],
      'einvoice_provider': row['einvoice_provider'],
      'auto_invoice_for_marketplace_orders':
          row['auto_invoice_for_marketplace_orders'],
    };

    return CompanySettings.fromJson(normalized);
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? ''}');
  }

  String _eInvoiceTypeToDb(EInvoiceType type) {
    switch (type) {
      case EInvoiceType.none:
        return 'none';
      case EInvoiceType.eArchive:
        return 'e_archive';
      case EInvoiceType.eInvoiceAndArchive:
        return 'e_invoice_and_archive';
    }
  }

  String _requireUserId() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      throw Exception(AppStrings.t('Oturum bulunamadı. Tekrar giriş yapın.'));
    }
    return user.id;
  }

  Future<Response<dynamic>> _tryGet(List<String> paths) async {
    DioException? lastError;
    for (final path in paths) {
      try {
        return await _client.dio.get(path);
      } on DioException catch (e) {
        lastError = e;
        if (e.response?.statusCode == 404) {
          continue;
        }
        rethrow;
      }
    }
    throw lastError ?? Exception('Firma ayarları için endpoint bulunamadı.');
  }

  Future<Response<dynamic>> _tryPost(
    List<String> paths,
    Map<String, dynamic> body,
  ) async {
    DioException? lastError;
    for (final path in paths) {
      try {
        return await _client.dio.post(path, data: body);
      } on DioException catch (e) {
        lastError = e;
        if (e.response?.statusCode == 404) {
          continue;
        }
        rethrow;
      }
    }
    throw lastError ?? Exception('Firma ayarları için endpoint bulunamadı.');
  }

  Future<Response<dynamic>> _tryPut(
    List<String> paths,
    Map<String, dynamic> body,
  ) async {
    DioException? lastError;
    for (final path in paths) {
      try {
        return await _client.dio.put(path, data: body);
      } on DioException catch (e) {
        lastError = e;
        if (e.response?.statusCode == 404) {
          continue;
        }
        rethrow;
      }
    }
    throw lastError ?? Exception('Firma ayarları için endpoint bulunamadı.');
  }

  Future<Response<dynamic>> _tryDelete(List<String> paths) async {
    DioException? lastError;
    for (final path in paths) {
      try {
        return await _client.dio.delete(path);
      } on DioException catch (e) {
        lastError = e;
        if (e.response?.statusCode == 404) {
          continue;
        }
        rethrow;
      }
    }
    throw lastError ?? Exception('Firma ayarları için endpoint bulunamadı.');
  }

  Map<String, dynamic> _unwrap(dynamic data) {
    if (data is Map<String, dynamic>) {
      final inner = data['data'];
      if (inner is Map<String, dynamic>) return inner;
      return data;
    }
    return const {};
  }

  List<Map<String, dynamic>> _unwrapList(dynamic data) {
    if (data is Map<String, dynamic>) {
      final dataField = data['data'];
      if (dataField is List) {
        return dataField.whereType<Map<String, dynamic>>().toList();
      }
      if (dataField is Map<String, dynamic>) return [dataField];
      if (data['items'] is List) {
        return (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .toList();
      }
    } else if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  String _friendlyMessage(DioException e, {required String fallback}) {
    final raw =
        e.response?.data?.toString() ?? e.message ?? e.error?.toString() ?? '';

    if (raw.toLowerCase().contains('base table or view not found')) {
      return 'Sunucu tarafında settings tabloları eksik. Lütfen backend migrasyonlarını çalıştırın.';
    }

    if (e.response?.data is Map && e.response?.data['message'] is String) {
      return e.response!.data['message'] as String;
    }

    return fallback;
  }

  String _friendlyTeamMessage(String raw, {required String fallback}) {
    final normalized = raw.toLowerCase();

    if (normalized.contains('could not find the function') ||
        normalized.contains('function public.') ||
        normalized.contains('team_invites') ||
        normalized.contains('tenant_id') ||
        normalized.contains(
          'structure of query does not match function result type',
        ) ||
        normalized.contains('result type')) {
      return AppStrings.t(
        'Ekip modulu veritabani tarafinda eksik veya eski surumde. supabase/migrations/20260312_team_roles.sql, supabase/migrations/20260312_team_shared_reads.sql, supabase/migrations/20260312_team_membership_repair.sql, supabase/migrations/20260312_team_context_backfill.sql ve supabase/migrations/20260312_auth_signup_guard.sql dosyalarini SQL Editor veya migration akisi ile yeniden calistir.',
      );
    }

    if (normalized.trim().isNotEmpty) {
      return raw;
    }

    return AppStrings.t(fallback);
  }
}
