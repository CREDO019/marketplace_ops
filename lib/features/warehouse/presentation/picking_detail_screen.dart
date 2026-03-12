import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/warehouse/application/picking_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/picking_task.dart';

class PickingDetailScreen extends ConsumerStatefulWidget {
  const PickingDetailScreen({super.key, required this.task});

  final PickingTask task;

  @override
  ConsumerState<PickingDetailScreen> createState() =>
      _PickingDetailScreenState();
}

class _PickingDetailScreenState extends ConsumerState<PickingDetailScreen> {
  late List<PickingItem> _items;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _items = widget.task.items;
  }

  int get _pickedTotal => _items.fold<int>(0, (sum, item) => sum + item.pickedQty);
  int get _requestedTotal =>
      _items.fold<int>(0, (sum, item) => sum + item.requestedQty);
  bool get _allPicked => _items.every((item) => item.pickedQty == item.requestedQty);
  bool get _hasProgress => _items.any((item) => item.pickedQty > 0);
  double get _progress =>
      _requestedTotal == 0 ? 0 : (_pickedTotal / _requestedTotal).clamp(0, 1);

  void _updatePicked(String itemId, int delta) {
    setState(() {
      _items = _items.map((item) {
        if (item.id != itemId) return item;
        final nextQty = (item.pickedQty + delta).clamp(0, item.requestedQty);
        return item.copyWith(pickedQty: nextQty);
      }).toList(growable: false);
    });
  }

  Future<void> _saveProgress() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(warehouseRepositoryProvider).savePickingProgress(
        taskId: widget.task.id,
        items: _items,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(
              _allPicked ? 'Toplama tamamlandı.' : 'Toplama ilerlemesi kaydedildi.',
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.secondary,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(e.toString().replaceFirst('Exception: ', '')),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      setState(() => _isSaving = false);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final progressTone = _allPicked
        ? AppColors.secondary
        : _hasProgress
        ? const Color(0xFF2563EB)
        : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.08),
              blurRadius: 22,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    progressTone.withValues(alpha: 0.96),
                    progressTone,
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: progressTone.withValues(alpha: 0.26),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: SizedBox(
                height: 58,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveProgress,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _allPicked
                              ? Icons.check_circle_rounded
                              : _hasProgress
                              ? Icons.save_rounded
                              : Icons.play_arrow_rounded,
                        ),
                  label: Text(
                    AppStrings.t(
                      _allPicked
                          ? 'Toplamayı tamamla'
                          : _hasProgress
                          ? 'İlerlemeyi kaydet'
                          : 'Görevi başlat',
                    ),
                    style: AppTextStyles.subtitle.copyWith(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
              top: -90,
              right: -50,
              child: _PickingOrb(
                size: 220,
                colors: [Color(0x332563EB), Color(0x002563EB)],
              ),
            ),
            const Positioned(
              top: 220,
              left: -70,
              child: _PickingOrb(
                size: 180,
                colors: [Color(0x2210B981), Color(0x0010B981)],
              ),
            ),
            SafeArea(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 140),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate.fixed([
                        Row(
                          children: [
                            _TopButton(
                              icon: Icons.arrow_back_ios_new_rounded,
                              onTap: () => Navigator.of(context).maybePop(),
                            ),
                            const Spacer(),
                            _TopButton(
                              icon: Icons.inventory_2_rounded,
                              isPrimary: true,
                              onTap: () {},
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF052E2B),
                                Color(0xFF0F766E),
                                Color(0xFF10B981),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0F766E).withValues(alpha: 0.28),
                                blurRadius: 34,
                                offset: const Offset(0, 18),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _HeroPill(
                                    icon: Icons.storefront_rounded,
                                    label: widget.task.channelName,
                                  ),
                                  _HeroPill(
                                    icon: Icons.receipt_long_rounded,
                                    label: widget.task.orderId,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                widget.task.customerName,
                                style: AppTextStyles.heading2.copyWith(
                                  color: Colors.white,
                                  fontSize: 28,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _HeroPill(
                                    icon: Icons.list_alt_rounded,
                                    label:
                                        '${widget.task.totalLines} ${AppStrings.t('kalem')}',
                                  ),
                                  _HeroPill(
                                    icon: Icons.inventory_2_rounded,
                                    label:
                                        '${widget.task.totalQuantity} ${AppStrings.t('adet')}',
                                  ),
                                  _HeroPill(
                                    icon: Icons.task_alt_rounded,
                                    label: AppStrings.t(
                                      _allPicked
                                          ? 'Hazır'
                                          : _hasProgress
                                          ? 'Toplanıyor'
                                          : 'Toplanacak',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  minHeight: 10,
                                  value: _progress,
                                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                AppStrings.t(
                                  'Toplanan: $_pickedTotal / $_requestedTotal adet',
                                ),
                                style: AppTextStyles.body.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _SectionTitle(
                          eyebrow: AppStrings.t('Toplama listesi'),
                          title: AppStrings.t('Kalemler'),
                          subtitle: AppStrings.t(
                            'Raf bazlı kalemleri say ve ilerlemeyi anlık kaydet.',
                          ),
                        ),
                        const SizedBox(height: 14),
                        ..._items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PickingItemCard(
                              item: item,
                              onIncrement: () => _updatePicked(item.id, 1),
                              onDecrement: () => _updatePicked(item.id, -1),
                            ),
                          ),
                        ),
                      ]),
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

class _PickingOrb extends StatelessWidget {
  const _PickingOrb({required this.size, required this.colors});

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

class _TopButton extends StatelessWidget {
  const _TopButton({required this.icon, required this.onTap, this.isPrimary = false});

  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: isPrimary ? AppGradients.secondary : null,
        color: isPrimary ? null : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPrimary ? Colors.transparent : AppColors.border,
        ),
      ),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(
          icon,
          color: isPrimary ? Colors.white : AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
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
          eyebrow.toUpperCase(),
          style: AppTextStyles.small.copyWith(
            color: AppColors.secondary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        Text(title, style: AppTextStyles.heading3),
        const SizedBox(height: 6),
        Text(subtitle, style: AppTextStyles.bodySecondary),
      ],
    );
  }
}

class _PickingItemCard extends StatelessWidget {
  const _PickingItemCard({
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
  });

  final PickingItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final isDone = item.pickedQty == item.requestedQty;
    final tone = isDone ? AppColors.secondary : const Color(0xFF2563EB);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tone.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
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
              color: tone.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: Icon(
              isDone ? Icons.check_circle_rounded : Icons.inventory_2_rounded,
              color: tone,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.t('SKU: ${item.sku}'),
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.t('Raf: ${item.location}'),
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniPill(
                      icon: Icons.list_alt_rounded,
                      label: '${item.requestedQty} ${AppStrings.t('istenen')}',
                      color: const Color(0xFF475569),
                    ),
                    _MiniPill(
                      icon: Icons.check_circle_rounded,
                      label: '${item.pickedQty} ${AppStrings.t('toplanan')}',
                      color: tone,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              IconButton.filledTonal(
                onPressed: onIncrement,
                style: IconButton.styleFrom(
                  backgroundColor: tone.withValues(alpha: 0.12),
                ),
                icon: Icon(Icons.add_rounded, color: tone),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  '${item.pickedQty}',
                  style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton.filledTonal(
                onPressed: onDecrement,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.background,
                ),
                icon: const Icon(
                  Icons.remove_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.small.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
