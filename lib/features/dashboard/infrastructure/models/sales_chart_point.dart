class SalesChartPoint {
  final DateTime date;
  final int orders;

  SalesChartPoint({required this.date, required this.orders});

  factory SalesChartPoint.fromJson(Map<String, dynamic> json) {
    DateTime parseDate() {
      final candidates = [
        json['date'],
        json['day'],
        json['label'],
        json['timestamp'],
      ];
      for (final raw in candidates) {
        if (raw == null) continue;
        if (raw is DateTime) return raw;
        if (raw is int) {
          return DateTime.fromMillisecondsSinceEpoch(raw * 1000);
        }
        final parsed = DateTime.tryParse(raw.toString());
        if (parsed != null) return parsed;
      }
      return DateTime.now();
    }

    int parseOrders() {
      final keys = ['orders', 'count', 'value', 'orderCount'];
      for (final key in keys) {
        final value = json[key];
        if (value == null) continue;
        if (value is num) return value.toInt();
        if (value is String) {
          final parsed = int.tryParse(value);
          if (parsed != null) return parsed;
        }
      }
      return 0;
    }

    return SalesChartPoint(
      date: parseDate(),
      orders: parseOrders(),
    );
  }
}
