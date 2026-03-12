class WarehouseBinOverview {
  final String id;
  final String code;
  final String name;
  final String zone;
  final bool isPickable;

  const WarehouseBinOverview({
    required this.id,
    required this.code,
    required this.name,
    required this.zone,
    required this.isPickable,
  });
}

class WarehouseOverview {
  final String id;
  final String code;
  final String name;
  final String warehouseType;
  final String city;
  final String country;
  final String address;
  final bool isActive;
  final bool isDefault;
  final int priority;
  final int binCount;
  final int productCount;
  final int lowStockCount;
  final int transferInFlightCount;
  final int openPurchaseCount;
  final int onHand;
  final int available;
  final int reserved;
  final int inbound;
  final int outbound;
  final int damaged;
  final List<WarehouseBinOverview> bins;

  const WarehouseOverview({
    required this.id,
    required this.code,
    required this.name,
    required this.warehouseType,
    required this.city,
    required this.country,
    required this.address,
    required this.isActive,
    required this.isDefault,
    required this.priority,
    required this.binCount,
    required this.productCount,
    required this.lowStockCount,
    required this.transferInFlightCount,
    required this.openPurchaseCount,
    required this.onHand,
    required this.available,
    required this.reserved,
    required this.inbound,
    required this.outbound,
    required this.damaged,
    required this.bins,
  });

  WarehouseOverview copyWith({
    String? id,
    String? code,
    String? name,
    String? warehouseType,
    String? city,
    String? country,
    String? address,
    bool? isActive,
    bool? isDefault,
    int? priority,
    int? binCount,
    int? productCount,
    int? lowStockCount,
    int? transferInFlightCount,
    int? openPurchaseCount,
    int? onHand,
    int? available,
    int? reserved,
    int? inbound,
    int? outbound,
    int? damaged,
    List<WarehouseBinOverview>? bins,
  }) {
    return WarehouseOverview(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      warehouseType: warehouseType ?? this.warehouseType,
      city: city ?? this.city,
      country: country ?? this.country,
      address: address ?? this.address,
      isActive: isActive ?? this.isActive,
      isDefault: isDefault ?? this.isDefault,
      priority: priority ?? this.priority,
      binCount: binCount ?? this.binCount,
      productCount: productCount ?? this.productCount,
      lowStockCount: lowStockCount ?? this.lowStockCount,
      transferInFlightCount:
          transferInFlightCount ?? this.transferInFlightCount,
      openPurchaseCount: openPurchaseCount ?? this.openPurchaseCount,
      onHand: onHand ?? this.onHand,
      available: available ?? this.available,
      reserved: reserved ?? this.reserved,
      inbound: inbound ?? this.inbound,
      outbound: outbound ?? this.outbound,
      damaged: damaged ?? this.damaged,
      bins: bins ?? this.bins,
    );
  }
}
