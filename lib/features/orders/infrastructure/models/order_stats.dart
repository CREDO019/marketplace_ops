import 'order.dart';
import 'order_status.dart';

class OrderStats {
  final int total;
  final int pending;
  final double todayRevenue;

  const OrderStats({
    required this.total,
    required this.pending,
    required this.todayRevenue,
  });

  factory OrderStats.fromResponse(dynamic data) {
    final map = _extractStatsMap(data);
    final ordersMap = _asMap(map['orders']);
    final revenueMap = _asMap(map['revenue']);
    final summaryMap = _asMap(map['summary']);
    final statsMap = _asMap(map['stats']);
    final statusMap = _asMap(map['status']);
    final statusCounts = _asMap(map['statusCounts'] ?? map['statuses']);

    int pickInt(List<dynamic> candidates) {
      for (final value in candidates) {
        final parsed = _parseInt(value);
        if (parsed != null) return parsed;
      }
      return 0;
    }

    double pickDouble(List<dynamic> candidates) {
      for (final value in candidates) {
        final parsed = _parseDouble(value);
        if (parsed != null) return parsed;
      }
      return 0.0;
    }

    return OrderStats(
      total: pickInt([
        map['total'],
        map['totalOrders'],
        map['orders'],
        ordersMap['total'],
        ordersMap['count'],
        statsMap['total'],
        summaryMap['total'],
        summaryMap['orders'],
      ]),
      pending: pickInt([
        map['pending'],
        map['pendingOrders'],
        map['pending_shipments'],
        ordersMap['pending'],
        statsMap['pending'],
        summaryMap['pending'],
        statusMap['pending'],
        statusCounts['pending'],
        statusCounts['new'],
        statusCounts['preparing'],
      ]),
      todayRevenue: pickDouble([
        map['todayRevenue'],
        map['revenueToday'],
        map['revenue_today'],
        map['today_revenue'],
        summaryMap['todayRevenue'],
        summaryMap['today_revenue'],
        revenueMap['today'],
        revenueMap['todayValue'],
        revenueMap['value'],
        revenueMap['amount'],
      ]),
    );
  }

  factory OrderStats.fromOrderList(List<Order> orders) {
    final now = DateTime.now();
    final todayRevenue = orders
        .where(
          (o) =>
              o.createdAt.year == now.year &&
              o.createdAt.month == now.month &&
              o.createdAt.day == now.day,
        )
        .fold<double>(0, (sum, o) => sum + o.total);

    final pending = orders
        .where(
          (o) =>
              OrderStatusX.fromString(o.status) == OrderStatus.newOrder ||
              OrderStatusX.fromString(o.status) == OrderStatus.preparing,
        )
        .length;

    return OrderStats(
      total: orders.length,
      pending: pending,
      todayRevenue: todayRevenue,
    );
  }

  static Map<String, dynamic> _extractStatsMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      final stats = _asMap(data['stats']);
      final inner = _asMap(data['data']);
      if (stats.isNotEmpty) return {...data, ...stats};
      if (inner.isNotEmpty) {
        final innerStats = _asMap(inner['stats']);
        if (innerStats.isNotEmpty) return {...inner, ...innerStats};
        return inner;
      }
      return data;
    }
    return const {};
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    return value is Map<String, dynamic> ? value : const {};
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      final normalized = value.replaceAll(',', '.');
      return double.tryParse(normalized);
    }
    return null;
  }
}
