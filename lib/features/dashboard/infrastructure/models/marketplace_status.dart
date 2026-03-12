class MarketplaceStatus {
  final String id;
  final String name;
  final String status;
  final DateTime? lastSync;
  final int? pendingIssues;

  const MarketplaceStatus({
    required this.id,
    required this.name,
    required this.status,
    this.lastSync,
    this.pendingIssues,
  });

  bool get isOnline {
    final normalized = status.toLowerCase();
    return normalized.contains('online') ||
        normalized.contains('active') ||
        normalized.contains('connected') ||
        normalized.contains('ok');
  }

  factory MarketplaceStatus.fromJson(Map<String, dynamic> json) {
    DateTime? tryParse(dynamic value) {
      if (value == null) return null;
      if (value is DateTime) return value;
      if (value is int) {
        return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      }
      return DateTime.tryParse(value.toString());
    }

    int? tryInt(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value);
      return null;
    }

    return MarketplaceStatus(
      id: (json['id'] ?? json['code'] ?? json['slug'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? '').toString(),
      status: (json['status'] ?? json['state'] ?? 'offline').toString(),
      lastSync: tryParse(json['lastSync'] ?? json['last_sync_at']),
      pendingIssues: tryInt(
        json['pendingIssues'] ??
            json['issues'] ??
            json['pendingOrders'] ??
            json['pending'],
      ),
    );
  }
}
