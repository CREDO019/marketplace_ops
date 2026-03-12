// lib/features/analytics/presentation/widgets/analytics_widgets.dart
import 'package:flutter/material.dart';

/// KPI Kartları için İkon ve Renk Mapper
class KpiStyleMapper {
  /// KPI başlığına göre uygun ikonu döndürür
  static IconData getIconByTitle(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('sipariş') || lowerTitle.contains('order')) {
      return Icons.shopping_cart_rounded;
    }
    if (lowerTitle.contains('gelir') ||
        lowerTitle.contains('ciro') ||
        lowerTitle.contains('revenue') ||
        lowerTitle.contains('₺')) {
      return Icons.monetization_on_rounded;
    }
    if (lowerTitle.contains('ürün') ||
        lowerTitle.contains('product') ||
        lowerTitle.contains('stok')) {
      return Icons.inventory_2_rounded;
    }
    if (lowerTitle.contains('müşteri') ||
        lowerTitle.contains('customer') ||
        lowerTitle.contains('kullanıcı')) {
      return Icons.people_rounded;
    }
    if (lowerTitle.contains('iade') || lowerTitle.contains('return')) {
      return Icons.assignment_return_rounded;
    }
    if (lowerTitle.contains('kargo') ||
        lowerTitle.contains('shipping') ||
        lowerTitle.contains('teslimat')) {
      return Icons.local_shipping_rounded;
    }
    if (lowerTitle.contains('görev') || lowerTitle.contains('task')) {
      return Icons.task_alt_rounded;
    }
    if (lowerTitle.contains('kanal') || lowerTitle.contains('channel')) {
      return Icons.store_rounded;
    }
    if (lowerTitle.contains('oran') ||
        lowerTitle.contains('rate') ||
        lowerTitle.contains('%')) {
      return Icons.percent_rounded;
    }

    return Icons.analytics_rounded;
  }

  /// KPI ID'sine göre tutarlı gradient döndürür (her zaman aynı renk)
  static LinearGradient getGradientById(String id) {
    final hash = id.hashCode.abs();
    final gradients = _gradientPalette;
    return gradients[hash % gradients.length];
  }

  /// KPI başlığına göre gradient döndürür
  static LinearGradient getGradientByTitle(String title) {
    final hash = title.hashCode.abs();
    final gradients = _gradientPalette;
    return gradients[hash % gradients.length];
  }

  /// Gradient shadow rengi
  static Color getShadowColor(String id) {
    final hash = id.hashCode.abs();
    final colors = _shadowColors;
    return colors[hash % colors.length];
  }

  static final List<LinearGradient> _gradientPalette = [
    // Primary Blue
    const LinearGradient(
      colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    // Success Green
    const LinearGradient(
      colors: [Color(0xFF10B981), Color(0xFF059669)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    // Warning Orange
    const LinearGradient(
      colors: [Color(0xFFFF6000), Color(0xFFFF8533)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    // Purple
    const LinearGradient(
      colors: [Color(0xFF7B2CBF), Color(0xFF9D4EDD)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    // Teal
    const LinearGradient(
      colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    // Pink
    const LinearGradient(
      colors: [Color(0xFFEC4899), Color(0xFFDB2777)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    // Indigo
    const LinearGradient(
      colors: [Color(0xFF4F46E5), Color(0xFF4338CA)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    // Amber
    const LinearGradient(
      colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  ];

  static final List<Color> _shadowColors = [
    const Color(0xFF2563EB), // Blue
    const Color(0xFF10B981), // Green
    const Color(0xFFFF6000), // Orange
    const Color(0xFF7B2CBF), // Purple
    const Color(0xFF0D9488), // Teal
    const Color(0xFFEC4899), // Pink
    const Color(0xFF4F46E5), // Indigo
    const Color(0xFFF59E0B), // Amber
  ];
}

/// Alert Severity için stil yardımcıları
class AlertStyleHelper {
  static Color getColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'info':
        return const Color(0xFF2563EB);
      case 'warning':
        return Colors.orange;
      case 'critical':
        return Colors.red;
      default:
        return const Color(0xFF2563EB);
    }
  }

  static IconData getIcon(String severity) {
    switch (severity.toLowerCase()) {
      case 'info':
        return Icons.info_outline_rounded;
      case 'warning':
        return Icons.warning_amber_rounded;
      case 'critical':
        return Icons.error_outline_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  static String getLabel(String severity) {
    switch (severity.toLowerCase()) {
      case 'info':
        return 'Bilgi';
      case 'warning':
        return 'Uyarı';
      case 'critical':
        return 'Kritik';
      default:
        return 'Bilgi';
    }
  }
}

/// Modül için ikon mapper
class ModuleIconMapper {
  static IconData getIcon(String? module) {
    if (module == null) return Icons.folder_outlined;

    final lower = module.toLowerCase();

    if (lower.contains('stok') || lower.contains('stock')) {
      return Icons.inventory_2_outlined;
    }
    if (lower.contains('sipariş') || lower.contains('order')) {
      return Icons.shopping_cart_outlined;
    }
    if (lower.contains('kargo') || lower.contains('shipping')) {
      return Icons.local_shipping_outlined;
    }
    if (lower.contains('ürün') || lower.contains('product')) {
      return Icons.category_outlined;
    }
    if (lower.contains('müşteri') || lower.contains('customer')) {
      return Icons.people_outline;
    }
    if (lower.contains('ödeme') || lower.contains('payment')) {
      return Icons.payment_outlined;
    }
    if (lower.contains('fatura') || lower.contains('invoice')) {
      return Icons.receipt_long_outlined;
    }
    if (lower.contains('kanal') || lower.contains('channel')) {
      return Icons.store_outlined;
    }

    return Icons.folder_outlined;
  }
}

/// Animasyon yardımcıları
class AnimationHelper {
  /// Staggered animasyon için Interval hesaplar
  static Interval getInterval(
    int index, {
    int delayPerItem = 100,
    int animationDuration = 400,
  }) {
    final start = (index * delayPerItem) / 1000;
    final end = ((index * delayPerItem) + animationDuration) / 1000;
    return Interval(start, end, curve: Curves.easeOut);
  }

  /// Scale animasyon için Interval
  static Interval getScaleInterval(
    int index, {
    int delayPerItem = 100,
    int animationDuration = 400,
  }) {
    final start = (index * delayPerItem) / 1000;
    final end = ((index * delayPerItem) + animationDuration) / 1000;
    return Interval(start, end, curve: Curves.easeOutBack);
  }
}

/// Değer formatlama yardımcıları
class ValueFormatter {
  /// Sayıyı formatlar (1000 -> 1K, 1000000 -> 1M)
  static String formatCompact(double value, {int decimals = 1}) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(decimals)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(decimals)}K';
    }
    return value.toStringAsFixed(value % 1 == 0 ? 0 : decimals);
  }

  /// KPI değerini formatlar
  static String formatKpiValue(double value, String suffix) {
    final formatted = value % 1 == 0
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '$formatted $suffix';
  }

  /// Yüzde değişimini formatlar
  static String formatChangePercent(double percent) {
    return '${percent > 0 ? '+' : ''}${percent.toStringAsFixed(1)}%';
  }
}

/// Reusable Shadow Builder
class ShadowBuilder {
  static List<BoxShadow> card({Color? color}) {
    return [
      BoxShadow(
        color: (color ?? Colors.black).withOpacity(0.05),
        blurRadius: 10,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> gradientCard(Color color) {
    return [
      BoxShadow(
        color: color.withOpacity(0.3),
        blurRadius: 12,
        offset: const Offset(0, 6),
      ),
    ];
  }

  static List<BoxShadow> elevated({Color? color}) {
    return [
      BoxShadow(
        color: (color ?? Colors.black).withOpacity(0.08),
        blurRadius: 16,
        offset: const Offset(0, 4),
      ),
    ];
  }
}

/// Reusable Border Radius
class AppBorderRadius {
  static const small = 12.0;
  static const medium = 16.0;
  static const large = 20.0;
  static const pill = 999.0;

  static BorderRadius circular(double radius) => BorderRadius.circular(radius);

  static BorderRadius get smallRadius => BorderRadius.circular(small);
  static BorderRadius get mediumRadius => BorderRadius.circular(medium);
  static BorderRadius get largeRadius => BorderRadius.circular(large);
  static BorderRadius get pillRadius => BorderRadius.circular(pill);
}

/// Reusable Spacing
class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

/// Kanal renkleri
class ChannelColors {
  static const trendyol = Color(0xFFFF6000);
  static const hepsiburada = Color(0xFFFF6C00);
  static const amazon = Color(0xFFFF9900);
  static const n11 = Color(0xFF7B2CBF);

  static Color getByName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('trendyol')) return trendyol;
    if (lower.contains('hepsiburada') || lower.contains('hepsi'))
      return hepsiburada;
    if (lower.contains('amazon')) return amazon;
    if (lower.contains('n11')) return n11;
    return Colors.grey;
  }
}

/// Status renkleri
class StatusColors {
  static const newOrder = Colors.orange;
  static const preparing = Color(0xFF2563EB);
  static const shipping = Color(0xFF0D9488);
  static const delivered = Color(0xFF10B981);
  static const cancelled = Colors.red;

  static Color getByStatus(String status) {
    final lower = status.toLowerCase();
    if (lower.contains('yeni') || lower.contains('new')) return newOrder;
    if (lower.contains('hazır') || lower.contains('preparing'))
      return preparing;
    if (lower.contains('kargo') || lower.contains('shipping')) return shipping;
    if (lower.contains('teslim') || lower.contains('delivered'))
      return delivered;
    if (lower.contains('iptal') ||
        lower.contains('iade') ||
        lower.contains('cancel')) {
      return cancelled;
    }
    return Colors.grey;
  }
}

/// Empty State Widget
class AnalyticsEmptyState extends StatelessWidget {
  const AnalyticsEmptyState({
    super.key,
    this.icon = Icons.check_circle_outline,
    this.iconColor = Colors.green,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppBorderRadius.mediumRadius,
        boxShadow: ShadowBuilder.card(),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: iconColor),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Loading State Widget
class AnalyticsLoadingState extends StatelessWidget {
  const AnalyticsLoadingState({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(message!, style: TextStyle(color: Colors.grey[600])),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error State Widget
class AnalyticsErrorState extends StatelessWidget {
  const AnalyticsErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Analitik veriler yüklenemedi',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar Dene'),
            ),
          ],
        ],
      ),
    );
  }
}
