import 'package:flutter/material.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';

class MarketplaceOpsLogo extends StatelessWidget {
  const MarketplaceOpsLogo({
    super.key,
    this.markSize = 88,
    this.showWordmark = true,
    this.titleColor,
    this.subtitle,
    this.subtitleColor,
    this.alignment = CrossAxisAlignment.center,
    this.titleSize = 28,
  });

  final double markSize;
  final bool showWordmark;
  final Color? titleColor;
  final String? subtitle;
  final Color? subtitleColor;
  final CrossAxisAlignment alignment;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final effectiveTitleColor = titleColor ?? AppColors.textPrimary;
    final effectiveSubtitleColor = subtitleColor ?? AppColors.textSecondary;

    if (!showWordmark) {
      return _LogoMark(size: markSize);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        _LogoMark(size: markSize),
        const SizedBox(height: 18),
        Text(
          AppStrings.t('Marketplace Ops'),
          textAlign: alignment == CrossAxisAlignment.center
              ? TextAlign.center
              : TextAlign.start,
          style: AppTextStyles.heading1.copyWith(
            color: effectiveTitleColor,
            fontSize: titleSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.9,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              AppStrings.t(subtitle!),
              textAlign: alignment == CrossAxisAlignment.center
                  ? TextAlign.center
                  : TextAlign.start,
              style: AppTextStyles.body.copyWith(
                color: effectiveSubtitleColor,
                fontSize: 15,
                height: 1.45,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.16),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/branding/marketplace_ops_mark.png',
        fit: BoxFit.cover,
      ),
    );
  }
}
