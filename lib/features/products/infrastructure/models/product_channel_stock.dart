class ProductChannelStock {
  final String channelName; // Trendyol, N11, Hepsiburada...
  final bool isActive;
  final int stock;
  final double price;

  ProductChannelStock({
    required this.channelName,
    required this.isActive,
    required this.stock,
    required this.price,
  });

  factory ProductChannelStock.fromJson(Map<String, dynamic> json) {
    return ProductChannelStock(
      channelName: json['channelName'] as String? ?? 'Kanal',
      isActive: json['isActive'] as bool? ?? true,
      stock: json['stock'] as int? ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0,
    );
  }
}
