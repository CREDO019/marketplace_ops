import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/order.dart';
import 'models/order_item.dart';
import 'models/order_stats.dart';
import 'models/order_status.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class OrdersRepository {
  final ApiClient _client;

  OrdersRepository(this._client);

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  Future<List<Order>> fetchOrders({String? status, String? channel}) async {
    if (_useSupabase) {
      return _fetchOrdersFromSupabase(status: status, channel: channel);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 500));
      return _generateMockOrders();
    }

    try {
      final query = <String, dynamic>{};
      if (status != null && status.isNotEmpty) query['status'] = status;
      if (channel != null && channel.isNotEmpty) query['channel'] = channel;

      final response = await _client.get(
        '/orders',
        query: query.isEmpty ? null : query,
      );

      log('GET /orders status: ${response.statusCode}');
      log('GET /orders query: $query');
      log('GET /orders body type: ${response.data.runtimeType}');
      log('GET /orders body: ${response.data}');

      final body = response.data;

      late final List<dynamic> list;
      if (body is List) {
        list = body;
      } else if (body is Map && body['data'] is List) {
        list = body['data'] as List;
      } else if (body is Map && body['orders'] is List) {
        list = body['orders'] as List;
      } else {
        throw Exception(
          AppStrings.t('Beklenmeyen response formatı: ${body.runtimeType}'),
        );
      }

      return list
          .map((e) => Order.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e, st) {
      log('fetchOrders DioException: ${e.message}', stackTrace: st);
      final msg =
          e.response?.data?['message']?.toString() ?? 'Siparişler alınamadı.';
      throw Exception(msg);
    } catch (e, st) {
      log('fetchOrders unknown error: $e', stackTrace: st);
      throw Exception(AppStrings.t('Siparişler alınamadı (Unknown): $e'));
    }
  }

  Future<Order> fetchOrderDetail(int id) async {
    if (_useSupabase) {
      return _fetchOrderDetailFromSupabase(id);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 400));
      final orders = _generateMockOrders();
      return orders.firstWhere(
        (order) => order.id == id,
        orElse: () => orders.first,
      );
    }

    try {
      final response = await _client.get('/orders/$id');
      final data = _extractMap(response.data);
      return Order.fromJson(data);
    } on DioException catch (e) {
      final message = (e.response?.data is Map)
          ? e.response?.data['message']?.toString() ??
                e.response?.data['error']?.toString()
          : null;
      throw Exception(message ?? 'Sipariş detayı alınamadı.');
    }
  }

  Future<Order> updateStatus({required int id, required String status}) async {
    if (_useSupabase) {
      return _updateOrderStatusInSupabase(id: id, status: status);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 300));
      final orders = _generateMockOrders();
      final order = orders.firstWhere(
        (o) => o.id == id,
        orElse: () => orders.first,
      );
      return Order(
        id: order.id,
        orderNo: order.orderNo,
        channel: order.channel,
        customerName: order.customerName,
        total: order.total,
        status: status,
        createdAt: order.createdAt,
        items: order.items,
      );
    }

    try {
      final response = await _client.patch(
        '/orders/$id/status',
        data: {'status': status},
      );
      final data = _extractMap(response.data);
      return Order.fromJson(data);
    } on DioException catch (e) {
      final message = (e.response?.data is Map)
          ? e.response?.data['message']?.toString() ??
                e.response?.data['error']?.toString()
          : null;
      throw Exception(message ?? 'Sipariş durumu güncellenemedi.');
    }
  }

  Future<OrderStats> fetchOrderStats() async {
    if (_useSupabase) {
      final orders = await fetchOrders();
      return OrderStats.fromOrderList(orders);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 250));
      final orders = _generateMockOrders();
      return OrderStats.fromOrderList(orders);
    }

    try {
      final response = await _client.get('/orders/stats');
      log('GET /orders/stats status: ${response.statusCode}');
      log('GET /orders/stats body: ${response.data}');
      return OrderStats.fromResponse(response.data);
    } on DioException catch (e, st) {
      log('fetchOrderStats DioException: ${e.message}', stackTrace: st);
      final message = (e.response?.data is Map)
          ? e.response?.data['message']?.toString() ??
                e.response?.data['error']?.toString()
          : null;
      throw Exception(message ?? 'Sipariş istatistikleri alınamadı.');
    } catch (e, st) {
      log('fetchOrderStats unknown error: $e', stackTrace: st);
      throw Exception(AppStrings.t('Sipariş istatistikleri alınamadı.'));
    }
  }

  Map<String, dynamic> _extractMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      final inner = data['data'];
      if (inner is Map<String, dynamic>) return inner;
      return data;
    }
    return <String, dynamic>{};
  }

  Future<List<Order>> _fetchOrdersFromSupabase({
    String? status,
    String? channel,
  }) async {
    try {
      var query = Supabase.instance.client.from('orders').select();

      if (status != null && status.isNotEmpty) {
        query = query.eq('status', status);
      }
      if (channel != null && channel.isNotEmpty) {
        query = query.eq('channel', channel);
      }

      final rows = List<Map<String, dynamic>>.from(
        await query.order('created_at', ascending: false),
      );

      return rows.map(_orderFromSupabaseRow).toList();
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase siparişler alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase siparişler alınamadı: $e'));
    }
  }

  Future<Order> _fetchOrderDetailFromSupabase(int id) async {
    try {
      final row = await Supabase.instance.client
          .from('orders')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (row == null) {
        throw Exception(AppStrings.t('Sipariş bulunamadı.'));
      }

      return _orderFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase sipariş detayı alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase sipariş detayı alınamadı: $e'));
    }
  }

  Future<Order> _updateOrderStatusInSupabase({
    required int id,
    required String status,
  }) async {
    try {
      final row = await Supabase.instance.client
          .from('orders')
          .update({'status': status})
          .eq('id', id)
          .select()
          .single();

      return _orderFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase sipariş durumu güncellenemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase sipariş durumu güncellenemedi: $e'),
      );
    }
  }

  Order _orderFromSupabaseRow(Map<String, dynamic> row) {
    final normalized = <String, dynamic>{
      'id': row['id'],
      'externalOrderNo': row['external_order_no'],
      'orderNo': row['external_order_no'],
      'channel': row['channel'],
      'customerName': row['customer_name'],
      'totalAmount': row['total_amount'],
      'status': row['status'],
      'createdAt': row['created_at'],
      'items': _normalizeItems(row['items']),
    };

    return Order.fromJson(normalized);
  }

  List<Map<String, dynamic>> _normalizeItems(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {
        return const [];
      }
    }

    return const [];
  }

  List<Order> _generateMockOrders() {
    final now = DateTime.now();
    Order buildOrder({
      required int id,
      required String orderNo,
      required String channel,
      required String customerName,
      required OrderStatus status,
      required int hoursAgo,
      required List<OrderItem> items,
    }) {
      final total = items.fold<double>(0, (sum, item) => sum + item.lineTotal);
      return Order(
        id: id,
        orderNo: orderNo,
        channel: channel,
        customerName: customerName,
        total: double.parse(total.toStringAsFixed(2)),
        status: status.apiValue,
        createdAt: now.subtract(Duration(hours: hoursAgo)),
        items: items,
      );
    }

    return [
      buildOrder(
        id: 1000,
        orderNo: 'MP-1000',
        channel: 'Trendyol',
        customerName: 'Müşteri 1',
        status: OrderStatus.newOrder,
        hoursAgo: 0,
        items: const [
          OrderItem(
            id: 1,
            sku: 'SKU-10001',
            name: 'Bluetooth Kulaklik',
            quantity: 1,
            price: 249.90,
          ),
          OrderItem(
            id: 2,
            sku: 'SKU-10002',
            name: 'Koruyucu Kilif',
            quantity: 2,
            price: 125.00,
          ),
        ],
      ),
      buildOrder(
        id: 1001,
        orderNo: 'MP-1001',
        channel: 'Hepsiburada',
        customerName: 'Müşteri 2',
        status: OrderStatus.preparing,
        hoursAgo: 4,
        items: const [
          OrderItem(
            id: 1,
            sku: 'SKU-10011',
            name: 'Robot Supurge',
            quantity: 1,
            price: 1299.00,
          ),
        ],
      ),
      buildOrder(
        id: 1002,
        orderNo: 'MP-1002',
        channel: 'Amazon',
        customerName: 'Müşteri 3',
        status: OrderStatus.shipped,
        hoursAgo: 8,
        items: const [
          OrderItem(
            id: 1,
            sku: 'SKU-10021',
            name: 'Termos Mug',
            quantity: 2,
            price: 149.50,
          ),
          OrderItem(
            id: 2,
            sku: 'SKU-10022',
            name: 'Kahve Seti',
            quantity: 1,
            price: 300.00,
          ),
        ],
      ),
      buildOrder(
        id: 1003,
        orderNo: 'MP-1003',
        channel: 'N11',
        customerName: 'Müşteri 4',
        status: OrderStatus.delivered,
        hoursAgo: 12,
        items: const [
          OrderItem(
            id: 1,
            sku: 'SKU-10031',
            name: 'Cok Amacli Organizer',
            quantity: 3,
            price: 89.90,
          ),
          OrderItem(
            id: 2,
            sku: 'SKU-10032',
            name: 'Masaustu Stand',
            quantity: 1,
            price: 130.30,
          ),
        ],
      ),
      buildOrder(
        id: 1004,
        orderNo: 'MP-1004',
        channel: 'Trendyol',
        customerName: 'Müşteri 5',
        status: OrderStatus.reshipment,
        hoursAgo: 16,
        items: const [
          OrderItem(
            id: 1,
            sku: 'SKU-10041',
            name: 'Akilli Saat',
            quantity: 1,
            price: 799.00,
          ),
          OrderItem(
            id: 2,
            sku: 'SKU-10042',
            name: 'Spor Kordon',
            quantity: 2,
            price: 100.25,
          ),
        ],
      ),
      buildOrder(
        id: 1005,
        orderNo: 'MP-1005',
        channel: 'Hepsiburada',
        customerName: 'Müşteri 6',
        status: OrderStatus.onHold,
        hoursAgo: 20,
        items: const [
          OrderItem(
            id: 1,
            sku: 'SKU-10051',
            name: 'LED Masa Lambasi',
            quantity: 1,
            price: 159.90,
          ),
          OrderItem(
            id: 2,
            sku: 'SKU-10052',
            name: 'Kitap Tutucu',
            quantity: 1,
            price: 240.00,
          ),
          OrderItem(
            id: 3,
            sku: 'SKU-10053',
            name: 'Kablo Duzenleyici',
            quantity: 2,
            price: 75.00,
          ),
        ],
      ),
    ];
  }
}
