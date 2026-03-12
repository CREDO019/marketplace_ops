enum StockMovementType {
  inbound, // Depoya giriş (satın alma, sayım düzeltme vb.)
  sale, // Satış (sipariş)
  returnInbound, // İade girişi
  adjustment, // Manuel düzeltme / sayım farkı
}

class StockMovement {
  final String id;
  final String productId;
  final StockMovementType type;
  final int quantity; // + veya - olabilir
  final String source; // örn: "#70001 – Trendyol" / "Stok sayım"
  final DateTime createdAt;
  final String? note;

  StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.source,
    required this.createdAt,
    this.note,
  });

  bool get isInbound => quantity > 0;

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    StockMovementType parseType(String? s) {
      switch ((s ?? '').toLowerCase()) {
        case 'inbound':
          return StockMovementType.inbound;
        case 'sale':
          return StockMovementType.sale;
        case 'returninbound':
        case 'return_inbound':
          return StockMovementType.returnInbound;
        case 'adjustment':
        default:
          return StockMovementType.adjustment;
      }
    }

    return StockMovement(
      id: json['id'] as String? ?? '',
      productId: json['productId'] as String? ?? '',
      type: parseType(json['type'] as String?),
      quantity: json['quantity'] as int? ?? 0,
      source: json['source'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      note: json['note'] as String?,
    );
  }
}
