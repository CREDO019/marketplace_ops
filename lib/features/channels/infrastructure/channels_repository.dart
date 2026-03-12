import 'dart:math';

import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/channel.dart';
import 'models/channel_status.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class ChannelsRepository {
  final ApiClient _client;

  ChannelsRepository(this._client);

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  Future<List<Channel>> fetchChannels() async {
    if (_useSupabase) {
      return _fetchChannelsFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      // MOCK veri
      await Future.delayed(const Duration(milliseconds: 500));
      final now = DateTime.now();
      final rand = Random();

      return [
        Channel(
          id: 'ch-trendyol',
          name: 'Trendyol',
          type: 'marketplace',
          status: ChannelStatus.connected,
          isActive: true,
          lastSyncAt: now.subtract(const Duration(minutes: 5)),
        ),
        Channel(
          id: 'ch-n11',
          name: 'N11',
          type: 'marketplace',
          status: ChannelStatus.connected,
          isActive: true,
          lastSyncAt: now.subtract(const Duration(minutes: 12)),
        ),
        Channel(
          id: 'ch-hepsiburada',
          name: 'Hepsiburada',
          type: 'marketplace',
          status: ChannelStatus.error,
          isActive: true,
          lastSyncAt: now.subtract(const Duration(hours: 1, minutes: 3)),
        ),
        Channel(
          id: 'ch-amazon',
          name: 'Amazon',
          type: 'marketplace',
          status: ChannelStatus.disconnected,
          isActive: false,
          lastSyncAt: now.subtract(Duration(hours: 6 + rand.nextInt(10))),
        ),
      ];
    }

    // GERÇEK API
    try {
      final response = await _client.dio.get('/channels');
      final list = (response.data as List).cast<Map<String, dynamic>>();
      return list.map(Channel.fromJson).toList();
    } on DioException catch (e) {
      final message =
          e.response?.data?['message']?.toString() ?? 'Kanallar alınamadı.';
      throw Exception(message);
    }
  }

  Future<bool> testConnection(String channelId) async {
    if (_useSupabase) {
      return _testConnectionInSupabase(channelId);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 800));
      // Demo: her zaman başarılı
      return true;
    }

    try {
      final response = await _client.dio.post(
        '/channels/$channelId/test-connection',
      );
      return response.data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<Channel> createChannel({
    required String name,
    required String type,
    required ChannelStatus status,
    required bool isActive,
  }) async {
    if (_useSupabase) {
      return _createChannelInSupabase(
        name: name,
        type: type,
        status: status,
        isActive: isActive,
      );
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 300));
      return Channel(
        id: 'ch-${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        type: type,
        status: status,
        isActive: isActive,
        lastSyncAt: DateTime.now(),
      );
    }

    try {
      final response = await _client.dio.post(
        '/channels',
        data: {
          'name': name,
          'type': type,
          'status': status.name,
          'isActive': isActive,
        },
      );
      return Channel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final message =
          e.response?.data?['message']?.toString() ?? 'Kanal eklenemedi.';
      throw Exception(message);
    }
  }

  Future<Channel> updateChannel({
    required String id,
    required String name,
    required String type,
    required ChannelStatus status,
    required bool isActive,
  }) async {
    if (_useSupabase) {
      return _updateChannelInSupabase(
        id: id,
        name: name,
        type: type,
        status: status,
        isActive: isActive,
      );
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 300));
      return Channel(
        id: id,
        name: name,
        type: type,
        status: status,
        isActive: isActive,
        lastSyncAt: DateTime.now(),
      );
    }

    try {
      final response = await _client.dio.patch(
        '/channels/$id',
        data: {
          'name': name,
          'type': type,
          'status': status.name,
          'isActive': isActive,
        },
      );
      return Channel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final message =
          e.response?.data?['message']?.toString() ?? 'Kanal güncellenemedi.';
      throw Exception(message);
    }
  }

  Future<void> deleteChannel(String id) async {
    if (_useSupabase) {
      await _deleteChannelInSupabase(id);
      return;
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 250));
      return;
    }

    try {
      await _client.dio.delete('/channels/$id');
    } on DioException catch (e) {
      final message =
          e.response?.data?['message']?.toString() ?? 'Kanal silinemedi.';
      throw Exception(message);
    }
  }

  Future<List<Channel>> _fetchChannelsFromSupabase() async {
    try {
      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('channels')
            .select()
            .order('name', ascending: true),
      );

      return rows.map(_channelFromSupabaseRow).toList();
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase kanalları alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kanalları alınamadı: $e'));
    }
  }

  Future<bool> _testConnectionInSupabase(String channelId) async {
    try {
      final row = await Supabase.instance.client
          .from('channels')
          .update({
            'status': 'connected',
            'is_active': true,
            'last_sync_at': DateTime.now().toIso8601String(),
          })
          .eq('id', channelId)
          .select('id')
          .maybeSingle();

      return row != null;
    } on PostgrestException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<Channel> _createChannelInSupabase({
    required String name,
    required String type,
    required ChannelStatus status,
    required bool isActive,
  }) async {
    try {
      final userId = _requireUserId();
      final row = await Supabase.instance.client
          .from('channels')
          .insert({
            'user_id': userId,
            'name': name,
            'type': type,
            'status': _statusToDb(status),
            'is_active': isActive,
            'last_sync_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      return _channelFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(AppStrings.t('Supabase kanal eklenemedi: ${e.message}'));
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kanal eklenemedi: $e'));
    }
  }

  Future<Channel> _updateChannelInSupabase({
    required String id,
    required String name,
    required String type,
    required ChannelStatus status,
    required bool isActive,
  }) async {
    try {
      final row = await Supabase.instance.client
          .from('channels')
          .update({
            'name': name,
            'type': type,
            'status': _statusToDb(status),
            'is_active': isActive,
            'last_sync_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id)
          .select()
          .single();
      return _channelFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase kanal güncellenemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kanal güncellenemedi: $e'));
    }
  }

  Future<void> _deleteChannelInSupabase(String id) async {
    try {
      await Supabase.instance.client.from('channels').delete().eq('id', id);
    } on PostgrestException catch (e) {
      throw Exception(AppStrings.t('Supabase kanal silinemedi: ${e.message}'));
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kanal silinemedi: $e'));
    }
  }

  String _statusToDb(ChannelStatus status) => status.name;

  String _requireUserId() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      throw Exception(AppStrings.t('Oturum bulunamadı. Tekrar giriş yapın.'));
    }
    return user.id;
  }

  Channel _channelFromSupabaseRow(Map<String, dynamic> row) {
    final normalized = <String, dynamic>{
      'id': row['id'],
      'name': row['name'],
      'type': row['type'],
      'status': row['status'],
      'isActive': row['is_active'],
      'lastSyncAt': row['last_sync_at'],
    };

    return Channel.fromJson(normalized);
  }
}
