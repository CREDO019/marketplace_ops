import 'order.dart';

class OrderItem {
  final int id;
  final String sku;
  final String name;
  final int quantity;
  final double price;

  const OrderItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.quantity,
    required this.price,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: Order.toInt(json['id']),
      sku: (json['sku'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      quantity: Order.toInt(json['quantity']),
      price: Order.toDouble(json['price']),
    );
  }

  double get lineTotal => quantity * price;
}
