enum AlertSeverity { info, warning, critical }

class AlertItem {
  final String id;
  final String title;
  final String description;
  final AlertSeverity severity;
  final DateTime createdAt;
  final String? relatedModule; // "Stok", "Sipariş", "Kargo" gibi

  AlertItem({
    required this.id,
    required this.title,
    required this.description,
    required this.severity,
    required this.createdAt,
    this.relatedModule,
  });

  factory AlertItem.fromJson(Map<String, dynamic> json) {
    AlertSeverity parseSeverity(String? s) {
      switch ((s ?? '').toLowerCase()) {
        case 'warning':
          return AlertSeverity.warning;
        case 'critical':
          return AlertSeverity.critical;
        case 'info':
        default:
          return AlertSeverity.info;
      }
    }

    return AlertItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      severity: parseSeverity(json['severity'] as String?),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      relatedModule: json['relatedModule'] as String?,
    );
  }
}
