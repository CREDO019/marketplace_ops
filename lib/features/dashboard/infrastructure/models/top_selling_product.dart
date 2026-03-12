class TopSellingProduct {
  final String sku;
  final String name;
  final int unitsSold;
  final double revenue;
  final String? channel;

  const TopSellingProduct({
    required this.sku,
    required this.name,
    required this.unitsSold,
    required this.revenue,
    this.channel,
  });

  factory TopSellingProduct.fromJson(Map<String, dynamic> json) {
    int readInt(dynamic value) {
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    double readDouble(dynamic value) {
      if (value is num) return value.toDouble();
      if (value is String) {
        final normalized = value.replaceAll(',', '.');
        return double.tryParse(normalized) ?? 0;
      }
      return 0;
    }

    return TopSellingProduct(
      sku: (json['sku'] ?? json['code'] ?? '').toString(),
      name: (json['name'] ?? json['productName'] ?? '').toString(),
      unitsSold: readInt(
        json['units'] ?? json['orders'] ?? json['quantitySold'],
      ),
      revenue: readDouble(json['revenue'] ?? json['amount'] ?? 0),
      channel: (json['channel'] ?? json['channelName'])?.toString(),
    );
  }
}
