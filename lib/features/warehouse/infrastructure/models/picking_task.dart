class PickingItem {
  final String id;
  final String productName;
  final String sku;
  final String location; // Raf / göz: A-05-12
  final int requestedQty;
  final int pickedQty;

  PickingItem({
    required this.id,
    required this.productName,
    required this.sku,
    required this.location,
    required this.requestedQty,
    required this.pickedQty,
  });

  PickingItem copyWith({int? pickedQty}) {
    return PickingItem(
      id: id,
      productName: productName,
      sku: sku,
      location: location,
      requestedQty: requestedQty,
      pickedQty: pickedQty ?? this.pickedQty,
    );
  }

  factory PickingItem.fromJson(Map<String, dynamic> json) {
    return PickingItem(
      id: json['id'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      location: json['location'] as String? ?? '',
      requestedQty: json['requestedQty'] as int? ?? 0,
      pickedQty: json['pickedQty'] as int? ?? 0,
    );
  }
}

enum PickingStatus {
  pending, // Toplanacak
  inProgress, // Toplanıyor
  completed, // Tamamlandı
}

enum PickingPriority { normal, high, urgent }

class PickingTask {
  final String id;
  final String orderId;
  final String channelName;
  final String customerName;
  final int totalLines;
  final int totalQuantity;
  final PickingStatus status;
  final PickingPriority priority;
  final String? assignedTo;
  final DateTime createdAt;
  final DateTime? dueAt;
  final List<PickingItem> items;

  PickingTask({
    required this.id,
    required this.orderId,
    required this.channelName,
    required this.customerName,
    required this.totalLines,
    required this.totalQuantity,
    required this.status,
    required this.priority,
    required this.createdAt,
    required this.items,
    this.assignedTo,
    this.dueAt,
  });

  factory PickingTask.fromJson(Map<String, dynamic> json) {
    final itemsJson = (json['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    PickingStatus parseStatus(String? s) {
      switch ((s ?? '').toLowerCase()) {
        case 'inprogress':
        case 'in_progress':
          return PickingStatus.inProgress;
        case 'completed':
          return PickingStatus.completed;
        case 'pending':
        default:
          return PickingStatus.pending;
      }
    }

    PickingPriority parsePriority(String? s) {
      switch ((s ?? '').toLowerCase()) {
        case 'high':
          return PickingPriority.high;
        case 'urgent':
          return PickingPriority.urgent;
        case 'normal':
        default:
          return PickingPriority.normal;
      }
    }

    return PickingTask(
      id: json['id'] as String? ?? '',
      orderId: json['orderId'] as String? ?? '',
      channelName: json['channelName'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      totalLines: json['totalLines'] as int? ?? 0,
      totalQuantity: json['totalQuantity'] as int? ?? 0,
      status: parseStatus(json['status'] as String?),
      priority: parsePriority(json['priority'] as String?),
      assignedTo: json['assignedTo'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      dueAt: json['dueAt'] != null
          ? DateTime.tryParse(json['dueAt'] as String)
          : null,
      items: itemsJson.map(PickingItem.fromJson).toList(),
    );
  }
}
