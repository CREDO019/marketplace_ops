import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/warehouse/application/stock_history_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/stock_movement.dart';

class StockMovementHistoryScreen extends ConsumerStatefulWidget {
  const StockMovementHistoryScreen({
    super.key,
    required this.productId,
    required this.productName,
    required this.sku,
  });

  final String productId;
  final String productName;
  final String sku;

  @override
  ConsumerState<StockMovementHistoryScreen> createState() =>
      _StockMovementHistoryScreenState();
}

class _StockMovementHistoryScreenState
    extends ConsumerState<StockMovementHistoryScreen> {
  DateFormat get _dateFormat => DateFormat('dd MMM yyyy, HH:mm', AppStrings.dateLocale);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(stockHistoryControllerProvider.notifier)
          .loadForProduct(widget.productId);
    });
  }

  Future<void> _refresh() {
    return ref
        .read(stockHistoryControllerProvider.notifier)
        .loadForProduct(widget.productId);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockHistoryControllerProvider);
    final movements = state.movements;
    final stats = _MovementStats.from(movements);

    if (state.isLoading && movements.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: const SafeArea(child: _HistoryLoadingState()),
      );
    }

    if (state.errorMessage != null && movements.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: SafeArea(
          child: _HistoryErrorState(
            message: state.errorMessage!,
            onRetry: _refresh,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF5F7FA), Color(0xFFFFFFFF)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -100,
              right: -70,
              child: _BackgroundOrb(
                size: 240,
                colors: [Color(0x3310B981), Color(0x0010B981)],
              ),
            ),
            const Positioned(
              top: 200,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x222563EB), Color(0x002563EB)],
              ),
            ),
            RefreshIndicator(
              color: AppColors.secondary,
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverSafeArea(
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed([
                          _TopBar(onBack: () => Navigator.of(context).pop()),
                          const SizedBox(height: 20),
                          _HistoryHero(
                            productName: widget.productName,
                            sku: widget.sku,
                            stats: stats,
                          ),
                          if (state.errorMessage != null &&
                              movements.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _InlineIssueBanner(
                              message:
                                  'Son yenilemede sorun oluştu. Son stok hareketleri gösteriliyor.',
                              onRetry: _refresh,
                            ),
                          ],
                          const SizedBox(height: 22),
                          const _SectionHeader(
                            eyebrow: 'HAREKET ZAMAN ÇİZGİSİ',
                            title: 'Son stok hareketleri',
                            subtitle:
                                'Her kayıt işlem tipi, kaynak, miktar ve not detayını birlikte taşır.',
                          ),
                          const SizedBox(height: 14),
                          if (movements.isEmpty)
                            const _EmptyCard(
                              icon: Icons.history_toggle_off_rounded,
                              title: 'Stok hareketi yok',
                              message:
                                  'Bu ürün için henüz stok hareket kaydı oluşmadı.',
                            )
                          else
                            ...movements.map(
                              (movement) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _MovementCard(
                                  movement: movement,
                                  dateFormat: _dateFormat,
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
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

class _MovementStats {
  const _MovementStats({
    required this.total,
    required this.inboundCount,
    required this.outboundCount,
    required this.adjustmentCount,
  });

  final int total;
  final int inboundCount;
  final int outboundCount;
  final int adjustmentCount;

  factory _MovementStats.from(List<StockMovement> movements) {
    var inbound = 0;
    var outbound = 0;
    var adjustment = 0;

    for (final movement in movements) {
      if (movement.quantity > 0) {
        inbound++;
      } else if (movement.quantity < 0) {
        outbound++;
      }

      if (movement.type == StockMovementType.adjustment) {
        adjustment++;
      }
    }

    return _MovementStats(
      total: movements.length,
      inboundCount: inbound,
      outboundCount: outbound,
      adjustmentCount: adjustment,
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            AppStrings.t('Stok hareketleri'),
            style: AppTextStyles.heading2.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _HistoryHero extends StatelessWidget {
  const _HistoryHero({
    required this.productName,
    required this.sku,
    required this.stats,
  });

  final String productName;
  final String sku;
  final _MovementStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF052E2B), Color(0xFF0F766E), Color(0xFF10B981)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.28),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -26,
            right: -8,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Text(
                  AppStrings.t('WAREHOUSE TRAIL'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                productName,
                style: AppTextStyles.heading2.copyWith(
                  color: Colors.white,
                  fontSize: 28,
                  height: 1.08,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.t('SKU: $sku'),
                style: AppTextStyles.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _HeroMetric(
                      label: 'Toplam kayıt',
                      value: '${stats.total}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Giriş',
                      value: '${stats.inboundCount}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Çıkış',
                      value: '${stats.outboundCount}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Text(
                  AppStrings.t(
                    'Manuel düzeltme kaydı: ${stats.adjustmentCount}',
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t(eyebrow),
          style: AppTextStyles.small.copyWith(
            color: AppColors.secondary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.t(title),
          style: AppTextStyles.heading3.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.t(subtitle),
          style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
        ),
      ],
    );
  }
}

class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.movement, required this.dateFormat});

  final StockMovement movement;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final color = _movementColor(movement);
    final typeLabel = _typeLabel(movement.type);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: color.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(_typeIcon(movement.type), color: color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        typeLabel,
                        style: AppTextStyles.subtitle.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _MovementBadge(
                      label:
                          '${movement.quantity > 0 ? '+' : ''}${movement.quantity} adet',
                      color: color,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _MovementMeta(
                  icon: Icons.edit_note_rounded,
                  text: movement.source,
                ),
                const SizedBox(height: 8),
                _MovementMeta(
                  icon: Icons.schedule_rounded,
                  text: dateFormat.format(movement.createdAt),
                ),
                if ((movement.note ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.notes_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            movement.note!,
                            style: AppTextStyles.caption.copyWith(height: 1.45),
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

class _MovementBadge extends StatelessWidget {
  const _MovementBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        AppStrings.t(label),
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MovementMeta extends StatelessWidget {
  const _MovementMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _InlineIssueBanner extends StatelessWidget {
  const _InlineIssueBanner({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFEA580C)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppStrings.t(message),
              style: AppTextStyles.caption.copyWith(
                color: const Color(0xFF9A3412),
                height: 1.45,
              ),
            ),
          ),
          TextButton(
            onPressed: () => onRetry(),
            child: Text(AppStrings.t('Tekrar dene')),
          ),
        ],
      ),
    );
  }
}

class _HistoryLoadingState extends StatelessWidget {
  const _HistoryLoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        SizedBox(height: 8),
        _LoadingBar(widthFactor: 0.44, height: 18),
        SizedBox(height: 20),
        _LoadingBox(height: 220),
        SizedBox(height: 18),
        _LoadingBox(height: 160),
        SizedBox(height: 12),
        _LoadingBox(height: 160),
        SizedBox(height: 12),
        _LoadingBox(height: 160),
      ],
    );
  }
}

class _LoadingBar extends StatelessWidget {
  const _LoadingBar({required this.widthFactor, required this.height});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width * widthFactor;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class _LoadingBox extends StatelessWidget {
  const _LoadingBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
    );
  }
}

class _HistoryErrorState extends StatelessWidget {
  const _HistoryErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.statusCancelled.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: AppColors.statusCancelled,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.t('Stok hareketleri alınamadı'),
                textAlign: TextAlign.center,
                style: AppTextStyles.heading3.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.t(message),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySecondary.copyWith(height: 1.5),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => onRetry(),
                child: Text(AppStrings.t('Tekrar yükle')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(icon, color: AppColors.secondary, size: 34),
          ),
          const SizedBox(height: 18),
          Text(
            AppStrings.t(title),
            textAlign: TextAlign.center,
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(message),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _BackgroundOrb extends StatelessWidget {
  const _BackgroundOrb({required this.size, required this.colors});

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
      ),
    );
  }
}

String _typeLabel(StockMovementType type) {
  switch (type) {
    case StockMovementType.inbound:
      return AppStrings.t('Depoya giriş');
    case StockMovementType.sale:
      return AppStrings.t('Satış düşümü');
    case StockMovementType.returnInbound:
      return AppStrings.t('İade girişi');
    case StockMovementType.adjustment:
      return AppStrings.t('Manuel düzeltme');
  }
}

IconData _typeIcon(StockMovementType type) {
  switch (type) {
    case StockMovementType.inbound:
      return Icons.south_rounded;
    case StockMovementType.sale:
      return Icons.north_rounded;
    case StockMovementType.returnInbound:
      return Icons.assignment_return_rounded;
    case StockMovementType.adjustment:
      return Icons.tune_rounded;
  }
}

Color _movementColor(StockMovement movement) {
  if (movement.quantity > 0) return AppColors.secondary;
  if (movement.quantity < 0) return AppColors.statusCancelled;
  return AppColors.textSecondary;
}
