import 'dart:math';

import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/kpi_card.dart';
import 'models/alert_item.dart';

enum AnalyticsRange { today, last7Days, last30Days }

class AnalyticsRepository {
  final ApiClient _client;

  AnalyticsRepository(this._client);

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  Future<(List<KpiCard>, List<AlertItem>)> fetchAnalytics(
    AnalyticsRange range,
  ) async {
    if (_useSupabase) {
      return _fetchAnalyticsFromSupabase(range);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 500));
      final rand = Random();
      final now = DateTime.now();

      // KPI kartları (mock)
      final kpis = <KpiCard>[
        KpiCard(
          id: 'orders',
          title: 'Sipariş',
          subtitle: _rangeLabel(range),
          value: (42 + rand.nextInt(30)).toDouble(),
          valueSuffix: 'adet',
          changePercent: 12.5,
          isPositive: true,
        ),
        KpiCard(
          id: 'revenue',
          title: 'Ciro',
          subtitle: _rangeLabel(range),
          value: (18500 + rand.nextInt(8000)).toDouble(),
          valueSuffix: '₺',
          changePercent: 8.3,
          isPositive: true,
        ),
        KpiCard(
          id: 'returns',
          title: 'İade oranı',
          subtitle: _rangeLabel(range),
          value: 3.4,
          valueSuffix: '%',
          changePercent: -1.1,
          isPositive: false,
        ),
        KpiCard(
          id: 'channels',
          title: 'Aktif kanal',
          subtitle: 'Toplam',
          value: 3,
          valueSuffix: 'adet',
        ),
      ];

      // Uyarılar (mock)
      final alerts = <AlertItem>[
        AlertItem(
          id: 'a1',
          title: 'Kritik stok: SKU-1003',
          description:
              'Trendyol kanalında SKU-1003 için stok 2 adedin altına düştü.',
          severity: AlertSeverity.critical,
          createdAt: now.subtract(const Duration(minutes: 15)),
          relatedModule: 'Stok',
        ),
        AlertItem(
          id: 'a2',
          title: 'Entegrasyon hatası: Trendyol',
          description:
              'Son 30 dakikadır Trendyol ürün senkronizasyonunda hata alındı.',
          severity: AlertSeverity.warning,
          createdAt: now.subtract(const Duration(minutes: 32)),
          relatedModule: 'Kanal',
        ),
        AlertItem(
          id: 'a3',
          title: 'İade oranı artışı',
          description:
              'Son 7 gün iade oranı, bir önceki döneme göre %1.2 arttı.',
          severity: AlertSeverity.info,
          createdAt: now.subtract(const Duration(hours: 3)),
          relatedModule: 'İade',
        ),
      ];

      return (kpis, alerts);
    }

    try {
      final response = await _client.dio.get(
        '/analytics/summary',
        queryParameters: {
          'range': switch (range) {
            AnalyticsRange.today => 'today',
            AnalyticsRange.last7Days => 'last7',
            AnalyticsRange.last30Days => 'last30',
          },
        },
      );

      final data = response.data as Map<String, dynamic>;
      final kpiList = (data['kpis'] as List).cast<Map<String, dynamic>>();
      final alertList = (data['alerts'] as List).cast<Map<String, dynamic>>();

      final kpis = kpiList.map(KpiCard.fromJson).toList();
      final alerts = alertList.map(AlertItem.fromJson).toList();

      return (kpis, alerts);
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message']?.toString() ??
          'Analitik veriler alınamadı.';
      throw Exception(msg);
    }
  }

  Future<(List<KpiCard>, List<AlertItem>)> _fetchAnalyticsFromSupabase(
    AnalyticsRange range,
  ) async {
    try {
      final now = DateTime.now();
      final start = _rangeStart(now, range);
      final period = _rangeDuration(range);
      final prevStart = start.subtract(period);
      final startIso = start.toIso8601String();
      final prevStartIso = prevStart.toIso8601String();

      final results = await Future.wait([
        Supabase.instance.client
            .from('orders')
            .select('id,total_amount,status,created_at')
            .gte('created_at', startIso),
        Supabase.instance.client
            .from('orders')
            .select('id,total_amount,status,created_at')
            .gte('created_at', prevStartIso)
            .lt('created_at', startIso),
        Supabase.instance.client
            .from('channels')
            .select('id,name,status,is_active,last_sync_at')
            .eq('is_active', true),
        Supabase.instance.client
            .from('products')
            .select('id,sku,name,total_stock,updated_at')
            .lte('total_stock', 2)
            .order('total_stock', ascending: true)
            .limit(5),
      ]);

      final currentOrders = List<Map<String, dynamic>>.from(results[0] as List);
      final previousOrders = List<Map<String, dynamic>>.from(
        results[1] as List,
      );
      final activeChannels = List<Map<String, dynamic>>.from(
        results[2] as List,
      );
      final lowStockProducts = List<Map<String, dynamic>>.from(
        results[3] as List,
      );

      final currentOrderCount = currentOrders.length;
      final previousOrderCount = previousOrders.length;

      final currentRevenue = currentOrders.fold<double>(
        0,
        (sum, row) => sum + _asDouble(row['total_amount']),
      );
      final previousRevenue = previousOrders.fold<double>(
        0,
        (sum, row) => sum + _asDouble(row['total_amount']),
      );

      final currentReturned = currentOrders.where((row) {
        final status = (row['status'] ?? '').toString().toLowerCase();
        return status == 'returned';
      }).length;
      final previousReturned = previousOrders.where((row) {
        final status = (row['status'] ?? '').toString().toLowerCase();
        return status == 'returned';
      }).length;

      final currentReturnRate = currentOrderCount == 0
          ? 0.0
          : (currentReturned / currentOrderCount) * 100;
      final previousReturnRate = previousOrderCount == 0
          ? 0.0
          : (previousReturned / previousOrderCount) * 100;

      final kpis = <KpiCard>[
        KpiCard(
          id: 'orders',
          title: 'Sipariş',
          subtitle: _rangeLabel(range),
          value: currentOrderCount.toDouble(),
          valueSuffix: 'adet',
          changePercent: _changePercent(
            currentOrderCount.toDouble(),
            previousOrderCount.toDouble(),
          ),
          isPositive: true,
        ),
        KpiCard(
          id: 'revenue',
          title: 'Ciro',
          subtitle: _rangeLabel(range),
          value: currentRevenue,
          valueSuffix: '₺',
          changePercent: _changePercent(currentRevenue, previousRevenue),
          isPositive: true,
        ),
        KpiCard(
          id: 'returns',
          title: 'İade oranı',
          subtitle: _rangeLabel(range),
          value: currentReturnRate,
          valueSuffix: '%',
          changePercent: _changePercent(currentReturnRate, previousReturnRate),
          isPositive: false,
        ),
        KpiCard(
          id: 'channels',
          title: 'Aktif kanal',
          subtitle: 'Toplam',
          value: activeChannels.length.toDouble(),
          valueSuffix: 'adet',
        ),
      ];

      final alerts = <AlertItem>[];

      for (final row in lowStockProducts) {
        final stock = _asInt(row['total_stock']);
        final sku = (row['sku'] ?? '').toString().trim();
        final name = (row['name'] ?? '').toString().trim();
        final id = (row['id'] ?? '').toString();
        final ref = sku.isNotEmpty ? sku : (name.isNotEmpty ? name : id);
        final isCritical = stock <= 0;

        alerts.add(
          AlertItem(
            id: 'stock-$id',
            title: '${isCritical ? 'Kritik stok' : 'Düşük stok'}: $ref',
            description:
                '${name.isNotEmpty ? name : 'Ürün'} için stok seviyesi $stock adete düştü.',
            severity: isCritical
                ? AlertSeverity.critical
                : AlertSeverity.warning,
            createdAt: _parseDate(row['updated_at']) ?? now,
            relatedModule: 'Stok',
          ),
        );
      }

      for (final row in activeChannels) {
        final status = (row['status'] ?? '').toString().toLowerCase();
        if (status == 'connected' || status == 'syncing') {
          continue;
        }

        final name = (row['name'] ?? 'Kanal').toString();
        alerts.add(
          AlertItem(
            id: 'channel-${row['id']}',
            title: 'Entegrasyon sorunu: $name',
            description:
                '$name kanalında bağlantı durumu "$status" olarak görünüyor.',
            severity: status == 'error'
                ? AlertSeverity.critical
                : AlertSeverity.warning,
            createdAt: _parseDate(row['last_sync_at']) ?? now,
            relatedModule: 'Kanal',
          ),
        );
      }

      if (currentReturnRate >= 8) {
        alerts.add(
          AlertItem(
            id: 'returns-rate',
            title: 'İade oranı kritik seviyede',
            description:
                '${_rangeLabel(range)} döneminde iade oranı %${currentReturnRate.toStringAsFixed(1)} oldu.',
            severity: AlertSeverity.critical,
            createdAt: now,
            relatedModule: 'İade',
          ),
        );
      } else if (currentReturnRate >= 4) {
        alerts.add(
          AlertItem(
            id: 'returns-rate',
            title: 'İade oranı yükseliyor',
            description:
                '${_rangeLabel(range)} döneminde iade oranı %${currentReturnRate.toStringAsFixed(1)} seviyesinde.',
            severity: AlertSeverity.warning,
            createdAt: now,
            relatedModule: 'İade',
          ),
        );
      }

      alerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return (kpis, alerts.take(10).toList(growable: false));
    } on PostgrestException catch (e) {
      throw Exception('Supabase analitik verileri alınamadı: ${e.message}');
    } catch (e) {
      throw Exception('Supabase analitik verileri alınamadı: $e');
    }
  }

  DateTime _rangeStart(DateTime now, AnalyticsRange range) {
    switch (range) {
      case AnalyticsRange.today:
        return DateTime(now.year, now.month, now.day);
      case AnalyticsRange.last7Days:
        return now.subtract(const Duration(days: 7));
      case AnalyticsRange.last30Days:
        return now.subtract(const Duration(days: 30));
    }
  }

  Duration _rangeDuration(AnalyticsRange range) {
    switch (range) {
      case AnalyticsRange.today:
        return const Duration(days: 1);
      case AnalyticsRange.last7Days:
        return const Duration(days: 7);
      case AnalyticsRange.last30Days:
        return const Duration(days: 30);
    }
  }

  double _changePercent(double current, double previous) {
    if (previous == 0 && current == 0) return 0;
    if (previous == 0) return 100;
    return ((current - previous) / previous) * 100;
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? 0}') ?? 0;
  }

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? 0}') ?? 0;
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  String _rangeLabel(AnalyticsRange range) {
    switch (range) {
      case AnalyticsRange.today:
        return 'Bugün';
      case AnalyticsRange.last7Days:
        return 'Son 7 gün';
      case AnalyticsRange.last30Days:
        return 'Son 30 gün';
    }
  }
}
