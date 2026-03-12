// lib/features/analytics/infrastructure/models/kpi_card.dart
class KpiCard {
  final String id;
  final String title;
  final String subtitle;
  final double value;
  final String valueSuffix; // "₺", "adet", "%" gibi
  final double? changePercent; // dünkü/önceki döneme göre değişim
  final bool isPositive; // true: artış iyi, false: artış kötü

  KpiCard({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.valueSuffix,
    this.changePercent,
    this.isPositive = true,
  });

  factory KpiCard.fromJson(Map<String, dynamic> json) {
    return KpiCard(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      value: (json['value'] as num?)?.toDouble() ?? 0,
      valueSuffix: json['valueSuffix'] as String? ?? '',
      changePercent: (json['changePercent'] as num?)?.toDouble(),
      isPositive: json['isPositive'] as bool? ?? true,
    );
  }
}
