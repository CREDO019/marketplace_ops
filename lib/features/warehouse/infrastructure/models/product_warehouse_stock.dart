class ProductBinStock {
  final String id;
  final String code;
  final String name;
  final String zone;
  final bool isPickable;
  final int onHand;
  final int available;
  final int reserved;
  final int inbound;
  final int outbound;
  final int damaged;

  const ProductBinStock({
    required this.id,
    required this.code,
    required this.name,
    required this.zone,
    required this.isPickable,
    required this.onHand,
    required this.available,
    required this.reserved,
    required this.inbound,
    required this.outbound,
    required this.damaged,
  });
}

class ProductWarehouseStock {
  final String warehouseId;
  final String warehouseCode;
  final String warehouseName;
  final String warehouseType;
  final String city;
  final bool isDefault;
  final bool isActive;
  final int onHand;
  final int available;
  final int reserved;
  final int inbound;
  final int outbound;
  final int damaged;
  final int safetyStock;
  final int reorderPoint;
  final int reorderQty;
  final DateTime? lastCountedAt;
  final List<ProductBinStock> bins;

  const ProductWarehouseStock({
    required this.warehouseId,
    required this.warehouseCode,
    required this.warehouseName,
    required this.warehouseType,
    required this.city,
    required this.isDefault,
    required this.isActive,
    required this.onHand,
    required this.available,
    required this.reserved,
    required this.inbound,
    required this.outbound,
    required this.damaged,
    required this.safetyStock,
    required this.reorderPoint,
    required this.reorderQty,
    required this.lastCountedAt,
    required this.bins,
  });

  bool get isLowStock => reorderPoint > 0 && available <= reorderPoint;
}
