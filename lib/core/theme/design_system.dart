import 'package:flutter/material.dart';

export '../localization/app_strings.dart';

/// Tasarım Sistemi - Renk Paleti ve Bileşenler
class AppColors {
  // Primary & Secondary
  static const primary = Color(0xFF2563EB);
  static const secondary = Color(0xFF10B981);

  // Status Colors
  static const statusNew = Color(0xFFFF6B00); // Orange
  static const statusPreparing = Color(0xFF2563EB); // Blue
  static const statusShipping = Color(0xFF14B8A6); // Teal
  static const statusDelivered = Color(0xFF10B981); // Green
  static const statusReshipment = Color(0xFF8B5CF6); // Purple
  static const statusOnHold = Color(0xFFF59E0B); // Amber
  static const statusCancelled = Color(0xFFEF4444); // Red

  // Channel Colors
  static const channelTrendyol = Color(0xFFFF6000);
  static const channelHepsiburada = Color(0xFFFF6C00);
  static const channelAmazon = Color(0xFFFF9900);
  static const channelN11 = Color(0xFF7B2CBF);

  // Neutral Colors
  static const white = Color(0xFFFFFFFF);
  static const background = Color(0xFFF8FAFC);
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);
}

/// Gradient Tanımları
class AppGradients {
  static const primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
  );

  static const secondary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF059669)],
  );

  static const orange = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6B00), Color(0xFFF97316)],
  );

  static const teal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF14B8A6), Color(0xFF0D9488)],
  );

  static LinearGradient forChannel(String channelName) {
    switch (channelName.toLowerCase()) {
      case 'trendyol':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF6000), Color(0xFFE55500)],
        );
      case 'hepsiburada':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF6C00), Color(0xFFE56100)],
        );
      case 'amazon':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF9900), Color(0xFFE58A00)],
        );
      case 'n11':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7B2CBF), Color(0xFF6A1FAF)],
        );
      default:
        return primary;
    }
  }
}

/// Spacing Değerleri
class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;

  static const double pageHorizontal = 20.0;
  static const double cardInner = 16.0;
  static const double cardGap = 12.0;
  static const double sectionGap = 24.0;
}

/// Border Radius Değerleri
class AppRadius {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double pill = 100.0;
}

/// Typography
class AppTextStyles {
  static const String fontFamily = 'SF Pro Display';

  static const heading1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static const heading2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static const heading3 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const subtitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: AppColors.textPrimary,
  );

  static const bodySecondary = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );

  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );

  static const small = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );
}

/// Animasyon Süreleri
class AppDurations {
  static const fast = Duration(milliseconds: 200);
  static const normal = Duration(milliseconds: 400);
  static const slow = Duration(milliseconds: 600);
  static const slower = Duration(milliseconds: 800);

  static const staggerDelay = Duration(milliseconds: 100);
}

/// Shadow Tanımları
class AppShadows {
  static List<BoxShadow> card([Color? color]) => [
    BoxShadow(
      color: (color ?? AppColors.primary).withOpacity(0.1),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> cardHover([Color? color]) => [
    BoxShadow(
      color: (color ?? AppColors.primary).withOpacity(0.2),
      blurRadius: 30,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> gradient(Color color) => [
    BoxShadow(
      color: color.withOpacity(0.3),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}
