import 'dart:convert';
import 'dart:math' as math;

import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order_item.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/dashboard_activity.dart';
import 'models/dashboard_summary.dart';
import 'models/low_stock_item.dart';
import 'models/marketplace_status.dart';
import 'models/sales_chart_point.dart';
import 'models/top_selling_product.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class DashboardRepository {
  DashboardRepository(this._client);

  final ApiClient _client;

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  Future<DashboardSummary> fetchSummary() async {
    if (_useSupabase) {
      return _fetchSummaryFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 300));
      return DashboardSummary(
        todaysOrders: 84,
        todaysRevenue: 96450,
        pendingShipments: 17,
        returnsToday: 2,
        totalChannels: 4,
      );
    }

    final response = await _client.get('/dashboard/summary');
    final summaryJson = _extractSummaryMap(response.data);
    return DashboardSummary.fromJson(summaryJson);
  }

  Future<List<SalesChartPoint>> fetchOrdersChart() async {
    if (_useSupabase) {
      return _fetchOrdersChartFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 200));
      final now = DateTime.now();
      final values = [24, 29, 33, 31, 38, 42, 36];
      return List.generate(7, (index) {
        final day = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: 6 - index));
        return SalesChartPoint(date: day, orders: values[index]);
      });
    }

    final response = await _client.get('/dashboard/charts');
    final series = _extractChartSeries(response.data);
    return series
        .whereType<Map<String, dynamic>>()
        .map(SalesChartPoint.fromJson)
        .toList();
  }

  Future<List<Order>> fetchRecentOrders({int limit = 10}) async {
    if (_useSupabase) {
      return _fetchRecentOrdersFromSupabase(limit: limit);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 200));
      return _mockOrders(limit);
    }

    final response = await _client.get(
      '/dashboard/recent-orders',
      query: {'limit': limit},
    );
    final list = _extractList(response.data);
    return list.whereType<Map<String, dynamic>>().map(Order.fromJson).toList();
  }

  Future<List<LowStockItem>> fetchLowStockItems({int limit = 15}) async {
    if (_useSupabase) {
      return _fetchLowStockItemsFromSupabase(limit: limit);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 200));
      return _mockLowStock(limit);
    }

    final response = await _client.get(
      '/dashboard/low-stock',
      query: {'limit': limit},
    );
    final list = _extractList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(LowStockItem.fromJson)
        .toList();
  }

  Future<List<MarketplaceStatus>> fetchMarketplaceStatuses() async {
    if (_useSupabase) {
      return _fetchMarketplaceStatusesFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 200));
      final now = DateTime.now();
      return [
        MarketplaceStatus(
          id: 'trendyol',
          name: 'Trendyol',
          status: 'online',
          lastSync: now.subtract(const Duration(minutes: 5)),
          pendingIssues: 0,
        ),
        MarketplaceStatus(
          id: 'n11',
          name: 'N11',
          status: 'online',
          lastSync: now.subtract(const Duration(minutes: 9)),
          pendingIssues: 0,
        ),
        MarketplaceStatus(
          id: 'amazon',
          name: 'Amazon',
          status: 'sync_delay',
          lastSync: now.subtract(const Duration(minutes: 17)),
          pendingIssues: 1,
        ),
      ];
    }

    final response = await _client.get('/dashboard/marketplaces-status');
    final list = _extractList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(MarketplaceStatus.fromJson)
        .toList();
  }

  Future<List<DashboardActivity>> fetchActivities({int limit = 20}) async {
    if (_useSupabase) {
      return _fetchActivitiesFromSupabase(limit: limit);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 200));
      return _mockActivities(limit);
    }

    final response = await _client.get(
      '/dashboard/activities',
      query: {'limit': limit},
    );
    final list = _extractList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(DashboardActivity.fromJson)
        .toList();
  }

  Future<List<TopSellingProduct>> fetchTopSelling({int limit = 5}) async {
    if (_useSupabase) {
      return _fetchTopSellingFromSupabase(limit: limit);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 200));
      return _mockTopSelling(limit);
    }

    final response = await _client.get(
      '/dashboard/top-selling',
      query: {'limit': limit},
    );
    final list = _extractList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(TopSellingProduct.fromJson)
        .toList();
  }

  Future<DashboardSummary> _fetchSummaryFromSupabase() async {
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final end = start.add(const Duration(days: 1));

      final orderRows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('orders')
            .select('id,total_amount,status,created_at')
            .gte('created_at', start.toUtc().toIso8601String())
            .lt('created_at', end.toUtc().toIso8601String()),
      );

      final shipmentRows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client.from('shipments').select('id,status'),
      );

      final channelRows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client.from('channels').select('id,is_active'),
      );

      final todaysRevenue = orderRows.fold<double>(
        0,
        (sum, row) => sum + _toDouble(row['total_amount']),
      );

      final returnsToday = orderRows
          .where((row) => _normalizeOrderStatus(row['status']) == 'returned')
          .length;

      final pendingShipments = shipmentRows
          .where((row) => _isPendingShipmentStatus(row['status']))
          .length;

      final activeChannels = channelRows
          .where((row) => _toBool(row['is_active'], fallback: true))
          .length;

      return DashboardSummary(
        todaysOrders: orderRows.length,
        todaysRevenue: todaysRevenue,
        pendingShipments: pendingShipments,
        returnsToday: returnsToday,
        totalChannels: activeChannels,
      );
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase panel özeti alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase panel özeti alınamadı: $e'));
    }
  }

  Future<List<SalesChartPoint>> _fetchOrdersChartFromSupabase() async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final start = today.subtract(const Duration(days: 6));

      final dayKeys = List.generate(
        7,
        (index) => start.add(Duration(days: index)),
      );

      final counts = <DateTime, int>{for (final day in dayKeys) day: 0};

      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('orders')
            .select('created_at')
            .gte('created_at', start.toUtc().toIso8601String())
            .lt(
              'created_at',
              today.add(const Duration(days: 1)).toUtc().toIso8601String(),
            )
            .order('created_at', ascending: true),
      );

      for (final row in rows) {
        final createdAt = _tryParseDate(row['created_at'])?.toLocal();
        if (createdAt == null) continue;

        final key = DateTime(createdAt.year, createdAt.month, createdAt.day);
        if (!counts.containsKey(key)) continue;
        counts[key] = (counts[key] ?? 0) + 1;
      }

      return dayKeys
          .map((day) => SalesChartPoint(date: day, orders: counts[day] ?? 0))
          .toList(growable: false);
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase sipariş grafiği alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase sipariş grafiği alınamadı: $e'));
    }
  }

  Future<List<Order>> _fetchRecentOrdersFromSupabase({
    required int limit,
  }) async {
    try {
      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('orders')
            .select(
              'id,external_order_no,channel,customer_name,total_amount,status,created_at,items',
            )
            .order('created_at', ascending: false)
            .limit(limit),
      );

      return rows.map(_orderFromSupabaseRow).toList(growable: false);
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase son siparişler alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase son siparişler alınamadı: $e'));
    }
  }

  Future<List<LowStockItem>> _fetchLowStockItemsFromSupabase({
    required int limit,
  }) async {
    try {
      const threshold = 10;
      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('products')
            .select('sku,name,total_stock,channel_stocks')
            .order('total_stock', ascending: true),
      );

      final items = <LowStockItem>[];
      for (final row in rows) {
        final available = _toInt(row['total_stock']);
        if (available > threshold) continue;

        items.add(
          LowStockItem(
            sku: (row['sku'] ?? '').toString(),
            name: (row['name'] ?? 'Ürün').toString(),
            available: available,
            threshold: threshold,
            channel: _extractFirstActiveChannelName(row['channel_stocks']),
          ),
        );

        if (items.length >= limit) break;
      }

      return items;
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase düşük stok verileri alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase düşük stok verileri alınamadı: $e'),
      );
    }
  }

  Future<List<MarketplaceStatus>>
  _fetchMarketplaceStatusesFromSupabase() async {
    try {
      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('channels')
            .select('id,name,status,last_sync_at,is_active')
            .order('name', ascending: true),
      );

      return rows
          .map((row) {
            final rawStatus = (row['status'] ?? 'disconnected').toString();
            final isActive = _toBool(row['is_active'], fallback: true);

            return MarketplaceStatus(
              id: (row['id'] ?? '').toString(),
              name: (row['name'] ?? 'Kanal').toString(),
              status: _mapMarketplaceStatus(
                rawStatus: rawStatus,
                isActive: isActive,
              ),
              lastSync: _tryParseDate(row['last_sync_at']),
              pendingIssues: _marketplaceIssueCount(
                rawStatus: rawStatus,
                isActive: isActive,
              ),
            );
          })
          .toList(growable: false);
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase kanal durumları alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase kanal durumları alınamadı: $e'));
    }
  }

  Future<List<DashboardActivity>> _fetchActivitiesFromSupabase({
    required int limit,
  }) async {
    try {
      final activities = <DashboardActivity>[];
      final now = DateTime.now();

      final orderRows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('orders')
            .select('id,external_order_no,status,channel,created_at')
            .order('created_at', ascending: false)
            .limit(math.max(limit, 8)),
      );

      for (final row in orderRows) {
        final orderNo = (row['external_order_no'] ?? '').toString();
        final channel = (row['channel'] ?? '').toString();
        final status = _normalizeOrderStatus(row['status']);
        activities.add(
          DashboardActivity(
            id: 'order-${row['id']}',
            title: 'Sipariş güncellendi',
            description:
                '$orderNo${channel.isNotEmpty ? ' • $channel' : ''} • ${_orderStatusDisplay(status)}',
            type: 'order',
            createdAt: _tryParseDate(row['created_at']) ?? now,
          ),
        );
      }

      final lowStockRows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('products')
            .select('sku,name,total_stock,updated_at')
            .lte('total_stock', 10)
            .order('total_stock', ascending: true)
            .limit(4),
      );

      for (final row in lowStockRows) {
        final sku = (row['sku'] ?? '').toString();
        final name = (row['name'] ?? 'Ürün').toString();
        final stock = _toInt(row['total_stock']);
        activities.add(
          DashboardActivity(
            id: 'stock-$sku',
            title: 'Düşük stok uyarısı',
            description: '$name ($sku) stoğu $stock adede düştü.',
            type: 'stock',
            createdAt: _tryParseDate(row['updated_at']) ?? now,
          ),
        );
      }

      final channelRows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('channels')
            .select('id,name,status,is_active,updated_at')
            .order('updated_at', ascending: false)
            .limit(10),
      );

      for (final row in channelRows) {
        final rawStatus = (row['status'] ?? '').toString();
        final isActive = _toBool(row['is_active'], fallback: true);
        if (_marketplaceIssueCount(rawStatus: rawStatus, isActive: isActive) <=
            0) {
          continue;
        }

        final name = (row['name'] ?? 'Kanal').toString();
        activities.add(
          DashboardActivity(
            id: 'channel-${row['id']}',
            title: 'Kanal senkronizasyon uyarısı',
            description:
                '$name kanalında durum: ${_channelStatusDisplay(rawStatus, isActive)}',
            type: 'channel',
            createdAt: _tryParseDate(row['updated_at']) ?? now,
          ),
        );
      }

      activities.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (activities.length > limit) {
        return activities.take(limit).toList(growable: false);
      }
      return activities;
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase aktiviteler alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase aktiviteler alınamadı: $e'));
    }
  }

  Future<List<TopSellingProduct>> _fetchTopSellingFromSupabase({
    required int limit,
  }) async {
    try {
      final since = DateTime.now().subtract(const Duration(days: 30));

      final orderRows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('orders')
            .select('items,channel,created_at')
            .gte('created_at', since.toUtc().toIso8601String()),
      );

      final aggregated = <String, Map<String, dynamic>>{};
      for (final orderRow in orderRows) {
        final orderChannel = (orderRow['channel'] ?? '').toString();
        final items = _normalizeItems(orderRow['items']);

        for (final item in items) {
          final sku = (item['sku'] ?? '').toString().trim();
          if (sku.isEmpty) continue;

          final name = (item['name'] ?? sku).toString();
          final quantityRaw = item['quantity'] ?? item['qty'] ?? item['count'];
          final quantity = math.max(_toInt(quantityRaw), 1);
          final unitPrice = _toDouble(
            item['price'] ?? item['unitPrice'] ?? item['amount'],
          );

          final current = aggregated.putIfAbsent(
            sku,
            () => {
              'name': name,
              'units': 0,
              'revenue': 0.0,
              'channel': orderChannel,
            },
          );

          current['units'] = _toInt(current['units']) + quantity;
          current['revenue'] =
              _toDouble(current['revenue']) + (quantity * unitPrice);

          final currentName = (current['name'] ?? '').toString();
          if ((currentName.isEmpty || currentName == sku) && name.isNotEmpty) {
            current['name'] = name;
          }

          final currentChannel = (current['channel'] ?? '').toString();
          if (currentChannel.isEmpty && orderChannel.isNotEmpty) {
            current['channel'] = orderChannel;
          }
        }
      }

      final result = aggregated.entries
          .map((entry) {
            final value = entry.value;
            return TopSellingProduct(
              sku: entry.key,
              name: (value['name'] ?? entry.key).toString(),
              unitsSold: _toInt(value['units']),
              revenue: _toDouble(value['revenue']),
              channel: (value['channel'] as String?)?.trim().isEmpty ?? true
                  ? null
                  : (value['channel'] as String),
            );
          })
          .toList(growable: false);

      result.sort((a, b) {
        final unitsComp = b.unitsSold.compareTo(a.unitsSold);
        if (unitsComp != 0) return unitsComp;
        return b.revenue.compareTo(a.revenue);
      });

      if (result.length > limit) {
        return result.take(limit).toList(growable: false);
      }
      return result;
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase çok satan ürünler alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase çok satan ürünler alınamadı: $e'));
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
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList(growable: false);
    }

    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList(growable: false);
        }
      } catch (_) {
        return const [];
      }
    }

    return const [];
  }

  String? _extractFirstActiveChannelName(dynamic channelStocksRaw) {
    final stocks = _normalizeChannelStocks(channelStocksRaw);
    if (stocks.isEmpty) return null;

    for (final stock in stocks) {
      final active = _toBool(stock['isActive'] ?? stock['is_active']);
      final name = (stock['channelName'] ?? stock['channel_name'] ?? '')
          .toString();
      if (active && name.isNotEmpty) return name;
    }

    final fallback =
        (stocks.first['channelName'] ?? stocks.first['channel_name'] ?? '')
            .toString();
    return fallback.isEmpty ? null : fallback;
  }

  List<Map<String, dynamic>> _normalizeChannelStocks(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList(growable: false);
    }

    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList(growable: false);
        }
      } catch (_) {
        return const [];
      }
    }

    return const [];
  }

  String _mapMarketplaceStatus({
    required String rawStatus,
    required bool isActive,
  }) {
    if (!isActive) return 'offline';

    final normalized = rawStatus.toLowerCase();
    if (normalized == 'connected') return 'online';
    if (normalized == 'syncing') return 'sync_delay';
    if (normalized == 'error') return 'sync_delay';
    if (normalized == 'disconnected') return 'offline';
    return 'offline';
  }

  int _marketplaceIssueCount({
    required String rawStatus,
    required bool isActive,
  }) {
    if (!isActive) return 0;

    final normalized = rawStatus.toLowerCase();
    if (normalized == 'error' || normalized == 'syncing') return 1;
    if (normalized == 'disconnected') return 1;
    return 0;
  }

  String _channelStatusDisplay(String rawStatus, bool isActive) {
    if (!isActive) return 'pasif';

    switch (rawStatus.toLowerCase()) {
      case 'connected':
        return 'bağlı';
      case 'syncing':
        return 'senkronize ediliyor';
      case 'error':
        return 'hata';
      case 'disconnected':
        return 'bağlı değil';
      default:
        return rawStatus;
    }
  }

  bool _isPendingShipmentStatus(dynamic statusRaw) {
    final status = (statusRaw ?? '').toString().toLowerCase();
    return status == 'pending' ||
        status == 'label_created' ||
        status == 'picked_up' ||
        status == 'in_transit';
  }

  String _normalizeOrderStatus(dynamic raw) {
    return (raw ?? '').toString().toLowerCase();
  }

  String _orderStatusDisplay(String normalizedStatus) {
    switch (normalizedStatus) {
      case 'new':
        return 'yeni';
      case 'preparing':
        return 'hazırlanıyor';
      case 'shipped':
      case 'in_transit':
        return 'kargoda';
      case 'delivered':
        return 'teslim edildi';
      case 'cancelled':
        return 'iptal';
      case 'returned':
        return 'iade';
      default:
        return normalizedStatus;
    }
  }

  DateTime? _tryParseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw * 1000);
    return DateTime.tryParse(raw.toString());
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) {
      final normalized = value.replaceAll(',', '.');
      return double.tryParse(normalized) ?? 0;
    }
    return 0;
  }

  bool _toBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return fallback;
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      final candidates = [
        data['data'],
        data['items'],
        data['result'],
        data['records'],
        data['list'],
      ];
      for (final candidate in candidates) {
        if (candidate is List) return candidate;
      }
    }
    return const [];
  }

  List<dynamic> _extractChartSeries(dynamic data) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      final keys = [
        'orders',
        'ordersTrend',
        'salesTrend',
        'orders_trend',
        'data',
        'series',
      ];
      for (final key in keys) {
        final candidate = data[key];
        if (candidate is List) return candidate;
      }
      final chart = data['chart'];
      if (chart is Map<String, dynamic>) {
        final nested = chart['data'] ?? chart['series'];
        if (nested is List) return nested;
      }
    }
    return const [];
  }

  List<Order> _mockOrders(int limit) {
    final channels = ['Trendyol', 'Hepsiburada', 'Amazon', 'N11'];
    final statuses = ['new', 'preparing', 'shipped', 'delivered'];
    final now = DateTime.now();
    return List.generate(
      limit,
      (index) => Order(
        id: 4000 + index,
        orderNo: 'MP-${4000 + index}',
        channel: channels[index % channels.length],
        customerName: 'Müşteri ${index + 1}',
        total: (320 + ((index * 73) % 680)).toDouble(),
        status: statuses[index % statuses.length],
        createdAt: now.subtract(Duration(minutes: 18 * index)),
        items: const <OrderItem>[],
      ),
    );
  }

  List<LowStockItem> _mockLowStock(int limit) {
    final base = [
      const LowStockItem(
        sku: 'SKU-101',
        name: 'Demo Ürün 1',
        available: 2,
        threshold: 10,
        channel: 'Trendyol',
      ),
      const LowStockItem(
        sku: 'SKU-102',
        name: 'Demo Ürün 2',
        available: 4,
        threshold: 10,
        channel: 'Amazon',
      ),
      const LowStockItem(
        sku: 'SKU-103',
        name: 'Demo Ürün 3',
        available: 6,
        threshold: 10,
        channel: 'N11',
      ),
    ];

    if (limit >= base.length) return base;
    return base.take(limit).toList(growable: false);
  }

  List<DashboardActivity> _mockActivities(int limit) {
    final now = DateTime.now();
    final base = [
      DashboardActivity(
        id: 'act-1',
        title: 'Sipariş güncellendi',
        description: 'MP-4201 • Trendyol • hazırlanıyor',
        type: 'order',
        createdAt: now.subtract(const Duration(minutes: 6)),
      ),
      DashboardActivity(
        id: 'act-2',
        title: 'Düşük stok uyarısı',
        description: 'Demo Ürün 1 (SKU-101) stoğu 2 adede düştü.',
        type: 'stock',
        createdAt: now.subtract(const Duration(minutes: 18)),
      ),
      DashboardActivity(
        id: 'act-3',
        title: 'Kanal senkronizasyon uyarısı',
        description: 'Amazon kanalında durum: senkronize ediliyor',
        type: 'channel',
        createdAt: now.subtract(const Duration(minutes: 31)),
      ),
    ];

    if (limit >= base.length) return base;
    return base.take(limit).toList(growable: false);
  }

  List<TopSellingProduct> _mockTopSelling(int limit) {
    final base = [
      const TopSellingProduct(
        sku: 'SKU-201',
        name: 'Çok Satan 1',
        unitsSold: 48,
        revenue: 12480,
        channel: 'Hepsiburada',
      ),
      const TopSellingProduct(
        sku: 'SKU-202',
        name: 'Çok Satan 2',
        unitsSold: 36,
        revenue: 9540,
        channel: 'Trendyol',
      ),
      const TopSellingProduct(
        sku: 'SKU-203',
        name: 'Çok Satan 3',
        unitsSold: 29,
        revenue: 7410,
        channel: 'Amazon',
      ),
    ];

    if (limit >= base.length) return base;
    return base.take(limit).toList(growable: false);
  }

  Map<String, dynamic> _extractSummaryMap(dynamic data) {
    if (data is! Map<String, dynamic>) return const {};

    final rootStats = data['stats'];
    final rootSummary = data['summary'];

    if (rootSummary is Map<String, dynamic>) {
      final merged = <String, dynamic>{
        ..._summaryFromStats(rootStats),
        ...rootSummary,
      };
      return merged;
    }

    final inner = data['data'];
    if (inner is Map<String, dynamic>) {
      final innerStats = inner['stats'];
      final innerSummary = inner['summary'];
      if (innerSummary is Map<String, dynamic>) {
        return {..._summaryFromStats(innerStats), ...innerSummary};
      }

      if (innerStats is Map<String, dynamic>) {
        return _summaryFromStats(innerStats);
      }
    }

    if (rootStats is Map<String, dynamic>) {
      return _summaryFromStats(rootStats);
    }

    return const {};
  }

  Map<String, dynamic> _summaryFromStats(dynamic statsSource) {
    if (statsSource is! Map<String, dynamic>) return const {};

    final orders = statsSource['orders'];
    final revenue = statsSource['revenue'];
    final marketplaces = statsSource['marketplaces'];
    final summary = statsSource['summary'];
    Map<String, dynamic> toMap(dynamic value) =>
        value is Map<String, dynamic> ? value : const {};

    final ordersMap = toMap(orders);
    final revenueMap = toMap(revenue);
    final marketplaceMap = toMap(marketplaces);
    final returnsMap = toMap(statsSource['returns']);
    final summaryMap = toMap(summary);

    dynamic pickReturns() {
      return ordersMap['returns'] ??
          ordersMap['returned'] ??
          ordersMap['return'] ??
          returnsMap['today'] ??
          returnsMap['count'] ??
          summaryMap['returnsToday'] ??
          summaryMap['returns_today'] ??
          statsSource['returns'] ??
          statsSource['returns_today'] ??
          statsSource['returnsToday'];
    }

    return {
      'todaysOrders': ordersMap['today'],
      'ordersToday': ordersMap['today'],
      'pendingShipments': ordersMap['pending'],
      'returnsToday': pickReturns(),
      'todaysRevenue': revenueMap['today'],
      'totalChannels':
          marketplaceMap['active'] ??
          marketplaceMap['connected'] ??
          marketplaceMap['total'],
    };
  }
}
