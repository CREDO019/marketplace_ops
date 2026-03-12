// lib/features/analytics/presentation/analytics_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/features/analytics/application/analytics_controller.dart';
import 'package:marketplace_ops/features/analytics/infrastructure/models/alert_item.dart';
import 'package:marketplace_ops/features/analytics/infrastructure/models/kpi_card.dart';
import 'package:marketplace_ops/features/analytics/infrastructure/analytics_repository.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';
import 'widgets/analytics_widgets.dart'; // Yardımcı widget'ları import edin

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen>
    with TickerProviderStateMixin {
  DateFormat get _dateFormat => DateFormat('dd.MM.yyyy HH:mm', AppStrings.dateLocale);
  late AnimationController _fadeController;
  late AnimationController _scaleController;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    Future.microtask(() {
      ref.read(analyticsControllerProvider.notifier).load();
      _fadeController.forward();
      _scaleController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  String _rangeLabel(AnalyticsRange range) {
    switch (range) {
      case AnalyticsRange.today:
        return AppStrings.t('Bugün');
      case AnalyticsRange.last7Days:
        return AppStrings.t('Son 7 gün');
      case AnalyticsRange.last30Days:
        return AppStrings.t('Son 30 gün');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(analyticsControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          AppStrings.t('Analitik & Raporlar'),
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(analyticsControllerProvider.notifier).load();
          _fadeController.reset();
          _scaleController.reset();
          _fadeController.forward();
          _scaleController.forward();
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Filtre Chip'leri
            FadeTransition(
              opacity: _fadeController,
              child: _buildFilterChips(state, context),
            ),

            const SizedBox(height: AppSpacing.xl),

            if (state.isLoading && state.kpis.isEmpty)
              const AnalyticsLoadingState(message: 'Veriler yükleniyor...'),

            if (state.errorMessage != null && state.kpis.isEmpty)
              AnalyticsErrorState(
                message: state.errorMessage!,
                onRetry: () =>
                    ref.read(analyticsControllerProvider.notifier).load(),
              ),

            if (state.kpis.isNotEmpty) ...[
              // KPI Başlığı
              FadeTransition(
                opacity: _fadeController,
                child: Text(
                  AppStrings.t('Özet KPI\'lar'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // KPI Grid
              _buildKpiGrid(state),
            ],

            const SizedBox(height: AppSpacing.xxl),

            // Kritik Uyarılar
            if (state.kpis.isNotEmpty) ...[
              FadeTransition(
                opacity: _fadeController,
                child: Row(
                  children: [
                    Text(
                      AppStrings.t('Kritik Uyarılar'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    if (state.alerts.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: AppBorderRadius.pillRadius,
                        ),
                        child: Text(
                          AppStrings.t('${state.alerts.length}'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              if (state.alerts.isEmpty)
                FadeTransition(
                  opacity: _fadeController,
                  child: const AnalyticsEmptyState(
                    icon: Icons.check_circle_outline,
                    iconColor: Colors.green,
                    title: 'Harika! Herşey yolunda',
                    subtitle: 'Şu anda gösterilecek kritik uyarı bulunmuyor.',
                  ),
                )
              else
                _buildAlertsList(state),
            ],

            const SizedBox(height: AppSpacing.xl),
            FadeTransition(
              opacity: _fadeController,
              child: Center(
                child: Text(
                  AppStrings.t('Veriler: ${_rangeLabel(state.range)}'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(state, BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppBorderRadius.mediumRadius,
        boxShadow: ShadowBuilder.card(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t('Zaman Aralığı'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _ModernFilterChip(
                label: 'Bugün',
                selected: state.range == AnalyticsRange.today,
                onTap: () => ref
                    .read(analyticsControllerProvider.notifier)
                    .changeRange(AnalyticsRange.today),
              ),
              _ModernFilterChip(
                label: 'Son 7 Gün',
                selected: state.range == AnalyticsRange.last7Days,
                onTap: () => ref
                    .read(analyticsControllerProvider.notifier)
                    .changeRange(AnalyticsRange.last7Days),
              ),
              _ModernFilterChip(
                label: 'Son 30 Gün',
                selected: state.range == AnalyticsRange.last30Days,
                onTap: () => ref
                    .read(analyticsControllerProvider.notifier)
                    .changeRange(AnalyticsRange.last30Days),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(state) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
        childAspectRatio: 1.35,
      ),
      itemCount: state.kpis.length,
      itemBuilder: (context, index) {
        return _AnimatedKpiCard(
          kpi: state.kpis[index],
          delay: index * 100,
          controller: _scaleController,
        );
      },
    );
  }

  Widget _buildAlertsList(state) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: state.alerts.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        return _AnimatedAlertCard(
          alert: state.alerts[index],
          dateFormat: _dateFormat,
          delay: index * 100,
          controller: _fadeController,
        );
      },
    );
  }
}

// Modern Filter Chip
class _ModernFilterChip extends StatelessWidget {
  const _ModernFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppBorderRadius.pillRadius,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                  )
                : null,
            color: selected ? null : Colors.white,
            borderRadius: AppBorderRadius.pillRadius,
            border: selected
                ? null
                : Border.all(color: Colors.grey[300]!, width: 1),
            boxShadow: selected
                ? ShadowBuilder.gradientCard(const Color(0xFF2563EB))
                : null,
          ),
          child: Text(
            AppStrings.t(label),
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Colors.white : Colors.grey[700],
            ),
          ),
        ),
      ),
    );
  }
}

// Animated KPI Card
class _AnimatedKpiCard extends StatelessWidget {
  const _AnimatedKpiCard({
    required this.kpi,
    required this.delay,
    required this.controller,
  });

  final KpiCard kpi;
  final int delay;
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final animation = CurvedAnimation(
      parent: controller,
      curve: AnimationHelper.getScaleInterval(delay ~/ 100),
    );

    return ScaleTransition(
      scale: animation,
      child: _GradientKpiCard(kpi: kpi),
    );
  }
}

// Gradient KPI Card
class _GradientKpiCard extends StatelessWidget {
  const _GradientKpiCard({required this.kpi});

  final KpiCard kpi;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueStr = ValueFormatter.formatKpiValue(kpi.value, kpi.valueSuffix);

    IconData? changeIcon;
    String? changeText;

    if (kpi.changePercent != null) {
      final p = kpi.changePercent!;
      changeText = ValueFormatter.formatChangePercent(p);
      final isGood = kpi.isPositive ? p >= 0 : p <= 0;
      changeIcon = isGood ? Icons.trending_up : Icons.trending_down;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: KpiStyleMapper.getGradientById(kpi.id),
        borderRadius: AppBorderRadius.largeRadius,
        boxShadow: ShadowBuilder.gradientCard(
          KpiStyleMapper.getShadowColor(kpi.id),
        ),
      ),
      child: Stack(
        children: [
          // İkon - Sağ üst
          Positioned(
            top: 14,
            right: 14,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: AppBorderRadius.smallRadius,
              ),
              child: Icon(
                KpiStyleMapper.getIconByTitle(kpi.title),
                color: Colors.white,
                size: 20,
              ),
            ),
          ),

          // İçerik
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kpi.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  kpi.subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Text(
                  valueStr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (changeText != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: AppBorderRadius.smallRadius,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (changeIcon != null)
                          Icon(changeIcon, size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          changeText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Animated Alert Card
class _AnimatedAlertCard extends StatelessWidget {
  const _AnimatedAlertCard({
    required this.alert,
    required this.dateFormat,
    required this.delay,
    required this.controller,
  });

  final AlertItem alert;
  final DateFormat dateFormat;
  final int delay;
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final animation = CurvedAnimation(
      parent: controller,
      curve: AnimationHelper.getInterval(delay ~/ 100),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(animation),
        child: _ModernAlertCard(alert: alert, dateFormat: dateFormat),
      ),
    );
  }
}

// Modern Alert Card
class _ModernAlertCard extends StatelessWidget {
  const _ModernAlertCard({required this.alert, required this.dateFormat});

  final AlertItem alert;
  final DateFormat dateFormat;

  Color _severityColor() {
    return AlertStyleHelper.getColor(alert.severity.name);
  }

  IconData _severityIcon() {
    return AlertStyleHelper.getIcon(alert.severity.name);
  }

  String _severityLabel() {
    return AlertStyleHelper.getLabel(alert.severity.name);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _severityColor();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppBorderRadius.mediumRadius,
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: ShadowBuilder.card(),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: AppBorderRadius.smallRadius,
              ),
              child: Icon(_severityIcon(), size: 22, color: color),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    alert.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: 6,
                    children: [
                      // Severity Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppBorderRadius.pillRadius,
                          color: color.withOpacity(0.1),
                        ),
                        child: Text(
                          _severityLabel(),
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      // Time Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppBorderRadius.pillRadius,
                          color: Colors.grey[100],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 12,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              dateFormat.format(alert.createdAt),
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Module Badge
                      if (alert.relatedModule != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppBorderRadius.pillRadius,
                            color: Colors.grey[100],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                ModuleIconMapper.getIcon(alert.relatedModule),
                                size: 12,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                alert.relatedModule!,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
