class DashboardSummary {
  final int todaysOrders;
  final double todaysRevenue;
  final int pendingShipments;
  final int returnsToday;
  final int totalChannels;

  DashboardSummary({
    required this.todaysOrders,
    required this.todaysRevenue,
    required this.pendingShipments,
    required this.returnsToday,
    required this.totalChannels,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final source = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    int readInt(List<String> keys) {
      for (final key in keys) {
        if (source.containsKey(key) && source[key] != null) {
          final value = source[key];
          if (value is num) return value.toInt();
          if (value is String) {
            final parsed = int.tryParse(value);
            if (parsed != null) return parsed;
          }
        }
      }
      return 0;
    }

    double readDouble(List<String> keys) {
      for (final key in keys) {
        if (source.containsKey(key) && source[key] != null) {
          final value = source[key];
          if (value is num) return value.toDouble();
          if (value is String) {
            final normalized = value.replaceAll(',', '.');
            final parsed = double.tryParse(normalized);
            if (parsed != null) return parsed;
          }
        }
      }
      return 0;
    }

    return DashboardSummary(
      todaysOrders: readInt([
        'todaysOrders',
        'ordersToday',
        'todays_orders',
        'orders_today',
      ]),
      todaysRevenue: readDouble([
        'todaysRevenue',
        'revenueToday',
        'todays_revenue',
        'revenue_today',
        'revenue',
      ]),
      pendingShipments: readInt([
        'pendingShipments',
        'pending_shipments',
        'shipmentsPending',
        'pending',
      ]),
      returnsToday: readInt([
        'returnsToday',
        'returns_today',
        'returns',
      ]),
      totalChannels: readInt([
        'totalChannels',
        'channels',
        'total_channels',
      ]),
    );
  }
}
