class StockCountLine {
  final String id;
  final String? balanceId;
  final String productId;
  final String sku;
  final String? barcode;
  final String productName;
  final String warehouseId;
  final String warehouseName;
  final String? binId;
  final String location;
  final int expectedQty;
  final int countedQty;
  final String? note;

  const StockCountLine({
    required this.id,
    required this.balanceId,
    required this.productId,
    required this.sku,
    required this.barcode,
    required this.productName,
    required this.warehouseId,
    required this.warehouseName,
    required this.binId,
    required this.location,
    required this.expectedQty,
    required this.countedQty,
    required this.note,
  });

  int get variance => countedQty - expectedQty;
  bool get hasVariance => variance != 0;

  StockCountLine copyWith({int? countedQty, String? note}) {
    return StockCountLine(
      id: id,
      balanceId: balanceId,
      productId: productId,
      sku: sku,
      barcode: barcode,
      productName: productName,
      warehouseId: warehouseId,
      warehouseName: warehouseName,
      binId: binId,
      location: location,
      expectedQty: expectedQty,
      countedQty: countedQty ?? this.countedQty,
      note: note ?? this.note,
    );
  }
}

class StockCountSession {
  final String? id;
  final String countNo;
  final String warehouseId;
  final String warehouseName;
  final String? binId;
  final String? binName;
  final String status;
  final List<StockCountLine> lines;

  const StockCountSession({
    required this.id,
    required this.countNo,
    required this.warehouseId,
    required this.warehouseName,
    required this.binId,
    required this.binName,
    required this.status,
    required this.lines,
  });

  int get totalExpected =>
      lines.fold<int>(0, (sum, line) => sum + line.expectedQty);

  int get totalCounted =>
      lines.fold<int>(0, (sum, line) => sum + line.countedQty);

  int get variance => totalCounted - totalExpected;

  int get varianceLineCount => lines.where((line) => line.hasVariance).length;

  StockCountSession copyWith({
    String? id,
    String? countNo,
    String? warehouseId,
    String? warehouseName,
    String? binId,
    String? binName,
    String? status,
    List<StockCountLine>? lines,
  }) {
    return StockCountSession(
      id: id ?? this.id,
      countNo: countNo ?? this.countNo,
      warehouseId: warehouseId ?? this.warehouseId,
      warehouseName: warehouseName ?? this.warehouseName,
      binId: binId ?? this.binId,
      binName: binName ?? this.binName,
      status: status ?? this.status,
      lines: lines ?? this.lines,
    );
  }
}
