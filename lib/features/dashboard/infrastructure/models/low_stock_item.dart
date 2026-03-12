class LowStockItem {
  final String sku;
  final String name;
  final int available;
  final int threshold;
  final String? channel;

  const LowStockItem({
    required this.sku,
    required this.name,
    required this.available,
    required this.threshold,
    this.channel,
  });

  bool get isCritical => threshold > 0 && available <= threshold;

  factory LowStockItem.fromJson(Map<String, dynamic> json) {
    int readInt(dynamic value) {
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) return parsed;
      }
      return 0;
    }

    return LowStockItem(
      sku: (json['sku'] ?? json['code'] ?? json['productSku'] ?? '').toString(),
      name:
          (json['name'] ?? json['productName'] ?? json['title'] ?? '').toString(),
      available: readInt(
        json['available'] ?? json['stock'] ?? json['quantity'],
      ),
      threshold: readInt(
        json['threshold'] ?? json['safetyStock'] ?? json['minStock'],
      ),
      channel: (json['channel'] ?? json['channelName'])?.toString(),
    );
  }
}
