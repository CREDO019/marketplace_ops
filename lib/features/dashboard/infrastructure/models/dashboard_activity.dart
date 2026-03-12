class DashboardActivity {
  final String id;
  final String title;
  final String description;
  final String type;
  final DateTime createdAt;

  const DashboardActivity({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.createdAt,
  });

  factory DashboardActivity.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is DateTime) return value;
      if (value is int) {
        return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      }
      return DateTime.tryParse(value.toString()) ?? DateTime.now();
    }

    return DashboardActivity(
      id: (json['id'] ?? json['uuid'] ?? '').toString(),
      title: (json['title'] ?? json['action'] ?? 'Aktivite').toString(),
      description:
          (json['description'] ?? json['detail'] ?? '').toString(),
      type: (json['type'] ?? json['category'] ?? '').toString(),
      createdAt: parseDate(
        json['createdAt'] ?? json['created_at'] ?? json['timestamp'],
      ),
    );
  }
}
