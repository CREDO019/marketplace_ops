import 'product_channel_stock.dart';

class Product {
  final String id;
  final String sku;
  final String? barcode;
  final String name;
  final String? imageUrl;
  final String? category;
  final int totalStock;
  final double basePrice;
  final List<ProductChannelStock> channelStocks;

  Product({
    required this.id,
    required this.sku,
    this.barcode,
    required this.name,
    required this.totalStock,
    required this.basePrice,
    required this.channelStocks,
    this.imageUrl,
    this.category,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final channelsJson = json['channelStocks'] as List<dynamic>? ?? [];
    return Product(
      id: json['id'].toString(),
      sku: json['sku'] as String? ?? '',
      barcode: json['barcode']?.toString(),
      name: json['name'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      category: json['category'] as String?,
      totalStock: json['totalStock'] as int? ?? 0,
      basePrice: (json['basePrice'] as num?)?.toDouble() ?? 0,
      channelStocks: channelsJson
          .map((e) => ProductChannelStock.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
