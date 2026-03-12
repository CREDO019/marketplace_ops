// lib/features/shipping/infrastructure/shipping_repository.dart
import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/shipment.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class ShippingRepository {
  final ApiClient _client;

  ShippingRepository(this._client);

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  /// Tüm kargo kayıtlarını getir
  Future<List<Shipment>> fetchShipments({
    ShipmentStatus? status,
    CargoCompany? carrier,
    String? searchQuery,
  }) async {
    if (_useSupabase) {
      return _fetchShipmentsFromSupabase(
        status: status,
        carrier: carrier,
        searchQuery: searchQuery,
      );
    }

    final queryParams = <String, dynamic>{};

    if (status != null) {
      queryParams['status'] = status.name;
    }
    if (carrier != null) {
      queryParams['carrier'] = carrier.code;
    }
    if (searchQuery != null && searchQuery.isNotEmpty) {
      queryParams['search'] = searchQuery;
    }

    try {
      final response = await _client.get('/shipments', query: queryParams);
      final data = response.data;

      late final List<dynamic> list;
      if (data is List) {
        list = data;
      } else if (data is Map && data['shipments'] is List) {
        list = data['shipments'] as List<dynamic>;
      } else if (data is Map && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else {
        throw Exception(
          AppStrings.t('Beklenmeyen response formatı: ${data.runtimeType}'),
        );
      }

      return list
          .map((json) => Shipment.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Mock data döndür (geliştirme aşaması için)
      return _generateMockShipments();
    }
  }

  /// Sipariş için kargo kaydı getir
  Future<Shipment?> getShipmentByOrderId(String orderId) async {
    if (_useSupabase) {
      return _getShipmentByOrderIdFromSupabase(orderId);
    }

    try {
      final response = await _client.get('/orders/$orderId/shipment');
      final data = response.data;

      if (data is Map && data['shipment'] != null) {
        return Shipment.fromJson(data['shipment'] as Map<String, dynamic>);
      }
      if (data is Map<String, dynamic>) {
        return Shipment.fromJson(data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Kargo etiketi oluştur
  Future<Shipment> createLabel(CreateLabelRequest request) async {
    if (_useSupabase) {
      return _createLabelInSupabase(request);
    }

    try {
      final response = await _client.post(
        '/shipments/labels',
        data: request.toJson(),
      );
      final data = response.data;
      final map = data is Map && data['shipment'] is Map
          ? data['shipment'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return Shipment.fromJson(map);
    } catch (_) {
      // Mock response
      return Shipment(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        orderId: request.orderId,
        orderNo: 'ORD-${DateTime.now().millisecondsSinceEpoch}',
        carrier: request.carrier,
        trackingNumber: _generateMockTrackingNumber(request.carrier),
        status: ShipmentStatus.labelCreated,
        createdAt: DateTime.now(),
        shippedAt: null,
        labelUrl: 'https://example.com/labels/mock.pdf',
        weight: request.weight,
        desi: request.desi,
      );
    }
  }

  /// Siparişi kargoya ver
  Future<Shipment> shipOrder({
    required String orderId,
    required CargoCompany carrier,
    required String trackingNumber,
    double? weight,
    String? desi,
  }) async {
    if (_useSupabase) {
      return _shipOrderInSupabase(
        orderId: orderId,
        carrier: carrier,
        trackingNumber: trackingNumber,
        weight: weight,
        desi: desi,
      );
    }

    try {
      final response = await _client.post(
        '/orders/$orderId/ship',
        data: {
          'carrier': carrier.code,
          'trackingNumber': trackingNumber,
          'weight': weight,
          'desi': desi,
        },
      );
      final data = response.data;
      final map = data is Map && data['shipment'] is Map
          ? data['shipment'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return Shipment.fromJson(map);
    } catch (_) {
      // Mock response
      return Shipment(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        orderId: orderId,
        orderNo: 'ORD-${DateTime.now().millisecondsSinceEpoch}',
        carrier: carrier,
        trackingNumber: trackingNumber,
        status: ShipmentStatus.pickedUp,
        createdAt: DateTime.now(),
        shippedAt: DateTime.now(),
        weight: weight,
        desi: desi,
      );
    }
  }

  /// Takip numarasını güncelle
  Future<Shipment> updateTracking(UpdateTrackingRequest request) async {
    if (_useSupabase) {
      return _updateTrackingInSupabase(request);
    }

    try {
      final response = await _client.patch(
        '/shipments/${request.shipmentId}/tracking',
        data: request.toJson(),
      );
      final data = response.data;
      final map = data is Map && data['shipment'] is Map
          ? data['shipment'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return Shipment.fromJson(map);
    } on DioException catch (e) {
      throw Exception(
        AppStrings.t('Takip numarası güncellenemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Takip numarası güncellenemedi: $e'));
    }
  }

  /// Kargo durumunu güncelle
  Future<Shipment> updateShipmentStatus({
    required String shipmentId,
    required ShipmentStatus status,
  }) async {
    if (_useSupabase) {
      return _updateShipmentStatusInSupabase(
        shipmentId: shipmentId,
        status: status,
      );
    }

    try {
      final response = await _client.patch(
        '/shipments/$shipmentId/status',
        data: {'status': status.name},
      );
      final data = response.data;
      final map = data is Map && data['shipment'] is Map
          ? data['shipment'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return Shipment.fromJson(map);
    } on DioException catch (e) {
      throw Exception(AppStrings.t('Durum güncellenemedi: ${e.message}'));
    } catch (e) {
      throw Exception(AppStrings.t('Durum güncellenemedi: $e'));
    }
  }

  /// Kargo etiketini indir
  Future<String> downloadLabel(String shipmentId) async {
    if (_useSupabase) {
      return _downloadLabelFromSupabase(shipmentId);
    }

    try {
      final response = await _client.get(
        '/shipments/$shipmentId/label/download',
      );
      final data = response.data;
      if (data is Map && data['url'] is String) {
        return data['url'] as String;
      }
      if (data is String) return data;
      return 'https://example.com/labels/$shipmentId.pdf';
    } catch (_) {
      // Mock URL
      return 'https://example.com/labels/$shipmentId.pdf';
    }
  }

  /// Toplu etiket oluştur
  Future<List<Shipment>> createBulkLabels(
    List<CreateLabelRequest> requests,
  ) async {
    if (_useSupabase) {
      final result = <Shipment>[];
      for (final req in requests) {
        result.add(await _createLabelInSupabase(req));
      }
      return result;
    }

    try {
      final response = await _client.post(
        '/shipments/labels/bulk',
        data: {'requests': requests.map((r) => r.toJson()).toList()},
      );
      final data = response.data;
      final list = data is Map && data['shipments'] is List
          ? data['shipments'] as List<dynamic>
          : data is List
          ? data
          : <dynamic>[];
      return list
          .map((json) => Shipment.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Mock response
      return requests
          .map(
            (req) => Shipment(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              orderId: req.orderId,
              orderNo: 'ORD-${DateTime.now().millisecondsSinceEpoch}',
              carrier: req.carrier,
              trackingNumber: _generateMockTrackingNumber(req.carrier),
              status: ShipmentStatus.labelCreated,
              createdAt: DateTime.now(),
              labelUrl: 'https://example.com/labels/mock.pdf',
              weight: req.weight,
              desi: req.desi,
            ),
          )
          .toList();
    }
  }

  /// İstatistikler
  Future<Map<String, int>> getShippingStats() async {
    if (_useSupabase) {
      final shipments = await fetchShipments();
      final pending = shipments
          .where((s) => s.status == ShipmentStatus.pending)
          .length;
      final labelCreated = shipments
          .where((s) => s.status == ShipmentStatus.labelCreated)
          .length;
      final inTransit = shipments
          .where(
            (s) =>
                s.status == ShipmentStatus.inTransit ||
                s.status == ShipmentStatus.pickedUp,
          )
          .length;
      final delivered = shipments
          .where((s) => s.status == ShipmentStatus.delivered)
          .length;

      return {
        'pending': pending,
        'labelCreated': labelCreated,
        'inTransit': inTransit,
        'delivered': delivered,
      };
    }

    try {
      final response = await _client.get('/shipments/stats');
      final data = response.data;
      if (data is Map) {
        return {
          'pending': data['pending'] as int? ?? 0,
          'labelCreated': data['labelCreated'] as int? ?? 0,
          'inTransit': data['inTransit'] as int? ?? 0,
          'delivered': data['delivered'] as int? ?? 0,
        };
      }
      throw Exception(AppStrings.t('Beklenmeyen istatistik formatı'));
    } catch (_) {
      // Mock stats
      return {
        'pending': 12,
        'labelCreated': 8,
        'inTransit': 24,
        'delivered': 156,
      };
    }
  }

  Future<List<Shipment>> _fetchShipmentsFromSupabase({
    ShipmentStatus? status,
    CargoCompany? carrier,
    String? searchQuery,
  }) async {
    try {
      var query = Supabase.instance.client.from('shipments').select();

      if (status != null) {
        if (status == ShipmentStatus.inTransit) {
          query = query.inFilter('status', const ['picked_up', 'in_transit']);
        } else if (status == ShipmentStatus.pending) {
          query = query.inFilter('status', const ['pending', 'label_created']);
        } else {
          query = query.eq('status', _statusToDb(status));
        }
      }
      if (carrier != null) {
        query = query.eq('carrier', carrier.code);
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = _sanitizeSearchQuery(searchQuery);
        if (q.isNotEmpty) {
          query = query.or(
            'order_no.ilike.%$q%,tracking_number.ilike.%$q%,customer_name.ilike.%$q%',
          );
        }
      }

      final rows = List<Map<String, dynamic>>.from(
        await query.order('created_at', ascending: false),
      );

      return rows.map(_shipmentFromSupabaseRow).toList();
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase kargo kayıtları alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kargo kayıtları alınamadı: $e'));
    }
  }

  Future<Shipment?> _getShipmentByOrderIdFromSupabase(String orderId) async {
    try {
      final row = await Supabase.instance.client
          .from('shipments')
          .select()
          .eq('order_id', orderId)
          .maybeSingle();

      if (row == null) return null;
      return _shipmentFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase kargo kaydı alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kargo kaydı alınamadı: $e'));
    }
  }

  Future<Shipment> _createLabelInSupabase(CreateLabelRequest request) async {
    try {
      final userId = _requireUserId();
      final existing = await _findShipmentByOrderId(
        userId: userId,
        orderId: request.orderId,
      );
      final orderInfo = await _resolveOrderInfo(request.orderId);

      final existingTracking = existing?['tracking_number']?.toString().trim();
      final trackingNumber =
          (existingTracking != null && existingTracking.isNotEmpty)
          ? existingTracking
          : _generateTrackingNumber(
              carrier: request.carrier,
              orderId: request.orderId,
            );

      final payload = <String, dynamic>{
        'order_no': (existing?['order_no'] ?? orderInfo.orderNo).toString(),
        'carrier': request.carrier.code,
        'tracking_number': trackingNumber,
        'status': _statusToDb(ShipmentStatus.labelCreated),
        'label_url': 'https://example.com/labels/${request.orderId}.pdf',
        'customer_name':
            (orderInfo.customerName ??
                existing?['customer_name']?.toString()) ??
            '',
        'weight': request.weight,
        'desi': request.desi,
        'metadata':
            request.metadata ??
            _toStringDynamicMap(existing?['metadata']) ??
            <String, dynamic>{},
      };

      final row = existing != null
          ? await Supabase.instance.client
                .from('shipments')
                .update(payload)
                .eq('id', existing['id'])
                .select()
                .single()
          : await Supabase.instance.client
                .from('shipments')
                .insert({
                  'user_id': userId,
                  'order_id': request.orderId,
                  ...payload,
                })
                .select()
                .single();

      await _syncOrderStatusFromShipment(
        shipmentRow: Map<String, dynamic>.from(row),
        shipmentStatus: ShipmentStatus.labelCreated,
      );

      return _shipmentFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase etiket oluşturulamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase etiket oluşturulamadı: $e'));
    }
  }

  Future<Shipment> _shipOrderInSupabase({
    required String orderId,
    required CargoCompany carrier,
    required String trackingNumber,
    double? weight,
    String? desi,
  }) async {
    try {
      final userId = _requireUserId();
      final existing = await _findShipmentByOrderId(
        userId: userId,
        orderId: orderId,
      );
      final orderInfo = await _resolveOrderInfo(orderId);
      final now = DateTime.now().toIso8601String();

      final payload = <String, dynamic>{
        'order_no': (existing?['order_no'] ?? orderInfo.orderNo).toString(),
        'carrier': carrier.code,
        'tracking_number': trackingNumber,
        'status': _statusToDb(ShipmentStatus.pickedUp),
        'shipped_at': now,
        'customer_name':
            (orderInfo.customerName ??
                existing?['customer_name']?.toString()) ??
            '',
        'weight': weight ?? existing?['weight'],
        'desi': desi ?? existing?['desi']?.toString(),
      };

      final row = existing != null
          ? await Supabase.instance.client
                .from('shipments')
                .update(payload)
                .eq('id', existing['id'])
                .select()
                .single()
          : await Supabase.instance.client
                .from('shipments')
                .insert({'user_id': userId, 'order_id': orderId, ...payload})
                .select()
                .single();

      await _syncOrderStatusFromShipment(
        shipmentRow: Map<String, dynamic>.from(row),
        shipmentStatus: ShipmentStatus.pickedUp,
      );

      return _shipmentFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase kargo sevki yapılamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kargo sevki yapılamadı: $e'));
    }
  }

  Future<Shipment> _updateTrackingInSupabase(
    UpdateTrackingRequest request,
  ) async {
    try {
      final now = DateTime.now().toIso8601String();
      final row = await Supabase.instance.client
          .from('shipments')
          .update({
            'tracking_number': request.trackingNumber,
            'status': _statusToDb(ShipmentStatus.pickedUp),
            'shipped_at': now,
          })
          .eq('id', request.shipmentId)
          .select()
          .single();

      await _syncOrderStatusFromShipment(
        shipmentRow: Map<String, dynamic>.from(row),
        shipmentStatus: ShipmentStatus.pickedUp,
      );

      return _shipmentFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase takip numarası güncellenemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase takip numarası güncellenemedi: $e'),
      );
    }
  }

  Future<Shipment> _updateShipmentStatusInSupabase({
    required String shipmentId,
    required ShipmentStatus status,
  }) async {
    try {
      final update = <String, dynamic>{'status': _statusToDb(status)};

      if (status == ShipmentStatus.pickedUp ||
          status == ShipmentStatus.inTransit) {
        update['shipped_at'] = DateTime.now().toIso8601String();
      }
      if (status == ShipmentStatus.delivered) {
        update['delivered_at'] = DateTime.now().toIso8601String();
      }

      final row = await Supabase.instance.client
          .from('shipments')
          .update(update)
          .eq('id', shipmentId)
          .select()
          .single();

      await _syncOrderStatusFromShipment(
        shipmentRow: Map<String, dynamic>.from(row),
        shipmentStatus: status,
      );

      return _shipmentFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase durum güncellenemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase durum güncellenemedi: $e'));
    }
  }

  Future<String> _downloadLabelFromSupabase(String shipmentId) async {
    try {
      final row = await Supabase.instance.client
          .from('shipments')
          .select('label_url')
          .eq('id', shipmentId)
          .maybeSingle();
      final url = row?['label_url']?.toString();
      if (url != null && url.isNotEmpty) return url;
      return 'https://example.com/labels/$shipmentId.pdf';
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase etiket bilgisi alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase etiket bilgisi alınamadı: $e'));
    }
  }

  Shipment _shipmentFromSupabaseRow(Map<String, dynamic> row) {
    final normalized = <String, dynamic>{
      'id': row['id'],
      'orderId': row['order_id'],
      'orderNo': row['order_no'],
      'carrier': row['carrier'],
      'trackingNumber': row['tracking_number'],
      'status': row['status'],
      'shippedAt': row['shipped_at'],
      'deliveredAt': row['delivered_at'],
      'createdAt': row['created_at'],
      'labelUrl': row['label_url'],
      'customerName': row['customer_name'],
      'customerAddress': row['customer_address'],
      'weight': row['weight'],
      'desi': row['desi'],
      'metadata': row['metadata'],
    };
    return Shipment.fromJson(normalized);
  }

  String _statusToDb(ShipmentStatus status) {
    switch (status) {
      case ShipmentStatus.pending:
        return 'pending';
      case ShipmentStatus.labelCreated:
        return 'label_created';
      case ShipmentStatus.pickedUp:
        return 'picked_up';
      case ShipmentStatus.inTransit:
        return 'in_transit';
      case ShipmentStatus.delivered:
        return 'delivered';
      case ShipmentStatus.returned:
        return 'returned';
      case ShipmentStatus.cancelled:
        return 'cancelled';
    }
  }

  String _requireUserId() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      throw Exception(AppStrings.t('Oturum bulunamadı. Tekrar giriş yapın.'));
    }
    return user.id;
  }

  Future<({String orderNo, String? customerName})> _resolveOrderInfo(
    String orderId,
  ) async {
    final parsed = int.tryParse(orderId);
    if (parsed == null) {
      try {
        final row = await Supabase.instance.client
            .from('orders')
            .select('external_order_no, customer_name')
            .eq('external_order_no', orderId)
            .maybeSingle();

        if (row != null) {
          return (
            orderNo: (row['external_order_no'] ?? 'ORD-$orderId').toString(),
            customerName: row['customer_name']?.toString(),
          );
        }
      } catch (_) {
        // Fallback aşağıda.
      }
      return (orderNo: 'ORD-$orderId', customerName: null);
    }

    try {
      final row = await Supabase.instance.client
          .from('orders')
          .select('external_order_no, customer_name')
          .eq('id', parsed)
          .maybeSingle();

      if (row == null) {
        return (orderNo: 'ORD-$orderId', customerName: null);
      }

      return (
        orderNo: (row['external_order_no'] ?? 'ORD-$orderId').toString(),
        customerName: row['customer_name']?.toString(),
      );
    } catch (_) {
      return (orderNo: 'ORD-$orderId', customerName: null);
    }
  }

  Future<Map<String, dynamic>?> _findShipmentByOrderId({
    required String userId,
    required String orderId,
  }) async {
    final row = await Supabase.instance.client
        .from('shipments')
        .select(
          'id,order_no,tracking_number,customer_name,weight,desi,metadata',
        )
        .eq('user_id', userId)
        .eq('order_id', orderId)
        .maybeSingle();

    if (row == null) return null;
    return Map<String, dynamic>.from(row);
  }

  String _sanitizeSearchQuery(String input) {
    return input
        .trim()
        .replaceAll(',', '')
        .replaceAll('%', '')
        .replaceAll('_', '')
        .replaceAll('(', '')
        .replaceAll(')', '');
  }

  Map<String, dynamic>? _toStringDynamicMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return null;
  }

  String _generateTrackingNumber({
    required CargoCompany carrier,
    required String orderId,
  }) {
    final suffix = DateTime.now().millisecondsSinceEpoch.toString();
    final compactOrderId = orderId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final shortOrder = compactOrderId.length > 6
        ? compactOrderId.substring(compactOrderId.length - 6)
        : compactOrderId.padLeft(6, '0');
    return '${carrier.code}$shortOrder$suffix';
  }

  Future<void> _syncOrderStatusFromShipment({
    required Map<String, dynamic> shipmentRow,
    required ShipmentStatus shipmentStatus,
  }) async {
    final orderStatus = _mapOrderStatusFromShipment(shipmentStatus);
    if (orderStatus == null) return;

    final rawOrderId = shipmentRow['order_id']?.toString().trim();
    final rawOrderNo = shipmentRow['order_no']?.toString().trim();
    if ((rawOrderId == null || rawOrderId.isEmpty) &&
        (rawOrderNo == null || rawOrderNo.isEmpty)) {
      return;
    }

    try {
      var updated = false;

      if (rawOrderId != null && rawOrderId.isNotEmpty) {
        final parsedOrderId = int.tryParse(rawOrderId);
        if (parsedOrderId != null) {
          final byId = await Supabase.instance.client
              .from('orders')
              .update({'status': orderStatus})
              .eq('id', parsedOrderId)
              .select('id')
              .maybeSingle();
          updated = byId != null;
        }

        if (!updated) {
          final byExternalNo = await Supabase.instance.client
              .from('orders')
              .update({'status': orderStatus})
              .eq('external_order_no', rawOrderId)
              .select('id')
              .maybeSingle();
          updated = byExternalNo != null;
        }
      }

      if (!updated && rawOrderNo != null && rawOrderNo.isNotEmpty) {
        final byOrderNo = await Supabase.instance.client
            .from('orders')
            .update({'status': orderStatus})
            .eq('external_order_no', rawOrderNo)
            .select('id')
            .maybeSingle();
        updated = byOrderNo != null;
      }

      if (!updated) {
        developer.log(
          '⚠️ [ShippingRepository] Sipariş statüsü senkronlanamadı. '
          'order_id=$rawOrderId order_no=$rawOrderNo target=$orderStatus',
          name: 'ShippingRepository',
        );
      }
    } catch (e) {
      developer.log(
        '⚠️ [ShippingRepository] Sipariş statüsü senkron hatası: $e',
        name: 'ShippingRepository',
      );
    }
  }

  String? _mapOrderStatusFromShipment(ShipmentStatus shipmentStatus) {
    switch (shipmentStatus) {
      case ShipmentStatus.pending:
        return null;
      case ShipmentStatus.labelCreated:
        return 'preparing';
      case ShipmentStatus.pickedUp:
      case ShipmentStatus.inTransit:
        return 'shipped';
      case ShipmentStatus.delivered:
        return 'delivered';
      case ShipmentStatus.returned:
        return 'returned';
      case ShipmentStatus.cancelled:
        return 'cancelled';
    }
  }

  // Mock data generators
  List<Shipment> _generateMockShipments() {
    final now = DateTime.now();
    return [
      Shipment(
        id: '1',
        orderId: 'ord_1',
        orderNo: 'ORD-2025-001',
        carrier: CargoCompany.mng,
        trackingNumber: '1234567890',
        status: ShipmentStatus.inTransit,
        createdAt: now.subtract(const Duration(days: 2)),
        shippedAt: now.subtract(const Duration(days: 1)),
        customerName: 'Ahmet Yılmaz',
        weight: 2.5,
        labelUrl: 'https://example.com/labels/1.pdf',
      ),
      Shipment(
        id: '2',
        orderId: 'ord_2',
        orderNo: 'ORD-2025-002',
        carrier: CargoCompany.yurtici,
        trackingNumber: null,
        status: ShipmentStatus.pending,
        createdAt: now.subtract(const Duration(hours: 3)),
        customerName: 'Ayşe Demir',
        weight: 1.2,
      ),
      Shipment(
        id: '3',
        orderId: 'ord_3',
        orderNo: 'ORD-2025-003',
        carrier: CargoCompany.aras,
        trackingNumber: '9876543210',
        status: ShipmentStatus.delivered,
        createdAt: now.subtract(const Duration(days: 5)),
        shippedAt: now.subtract(const Duration(days: 4)),
        deliveredAt: now.subtract(const Duration(days: 1)),
        customerName: 'Mehmet Kaya',
        weight: 3.8,
        labelUrl: 'https://example.com/labels/3.pdf',
      ),
    ];
  }

  String _generateMockTrackingNumber(CargoCompany carrier) {
    final random = DateTime.now().millisecondsSinceEpoch;
    switch (carrier) {
      case CargoCompany.mng:
        return 'MNG$random';
      case CargoCompany.yurtici:
        return 'YK$random';
      case CargoCompany.aras:
        return 'AR$random';
      case CargoCompany.ptt:
        return 'PTT$random';
      default:
        return 'TRK$random';
    }
  }
}
