import 'order_item.dart';
import 'order_status.dart';

class Order {
  final int id;
  final String orderNo;
  final String channel;
  final String customerName;
  final double total;
  final String status;
  final DateTime createdAt;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.orderNo,
    required this.channel,
    required this.customerName,
    required this.total,
    required this.status,
    required this.createdAt,
    required this.items,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: toInt(json['id']),
      orderNo: (json['externalOrderNo'] ?? json['orderNo'] ?? '').toString(),
      channel: (json['channel'] ?? json['channelName'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      total: toDouble(json['totalAmount'] ?? json['total']),
      status: OrderStatusX.fromString(json['status'] ?? 'new').apiValue,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  // Hem int hem string hem double kabul eden güvenli int dönüşümü
  static int toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  // 1, "1", "1.5", 1.5 hepsini double'a çevir
  static double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      final normalized = value.replaceAll(',', '.');
      return double.tryParse(normalized) ?? 0.0;
    }
    return 0.0;
  }
}
