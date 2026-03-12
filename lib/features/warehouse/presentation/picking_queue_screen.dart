import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/warehouse/application/picking_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/picking_task.dart';
import 'package:marketplace_ops/features/warehouse/presentation/picking_detail_screen.dart';

class PickingQueueScreen extends ConsumerStatefulWidget {
  const PickingQueueScreen({super.key});

  @override
  ConsumerState<PickingQueueScreen> createState() => _PickingQueueScreenState();
}

class _PickingQueueScreenState extends ConsumerState<PickingQueueScreen> {
  DateFormat get _dateFormat => DateFormat('HH:mm', AppStrings.dateLocale);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(pickingControllerProvider.notifier).loadQueue();
    });
  }

  Future<void> _refresh() {
    return ref.read(pickingControllerProvider.notifier).loadQueue();
  }

  Future<void> _openTask(PickingTask task) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PickingDetailScreen(task: task)),
    );

    if (!mounted || updated != true) return;
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pickingControllerProvider);
    final tasks = state.tasks;
    final pendingCount = tasks.where((task) => task.status == PickingStatus.pending).length;
    final inProgressCount = tasks.where((task) => task.status == PickingStatus.inProgress).length;
    final completedCount = tasks.where((task) => task.status == PickingStatus.completed).length;
    final urgentCount = tasks.where((task) => task.priority == PickingPriority.urgent).length;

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
              right: -40,
              child: _QueueOrb(
                size: 220,
                colors: [Color(0x332563EB), Color(0x002563EB)],
              ),
            ),
            const Positioned(
              top: 220,
              left: -80,
              child: _QueueOrb(
                size: 200,
                colors: [Color(0x2210B981), Color(0x0010B981)],
              ),
            ),
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
                                icon: Icons.refresh_rounded,
                                isPrimary: true,
                                onTap: () => _refresh(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _QueueHero(
                            pendingCount: pendingCount,
                            inProgressCount: inProgressCount,
                            completedCount: completedCount,
                            urgentCount: urgentCount,
                          ),
                          const SizedBox(height: 24),
                          _SectionTitle(
                            eyebrow: AppStrings.t('Toplama akışı'),
                            title: AppStrings.t('Görev kuyruğu'),
                            subtitle: AppStrings.t(
                              'Siparişleri öncelik, ilerleme ve toplama baskısına göre sırala.',
                            ),
                            trailing: _TinyBadge(
                              label: AppStrings.t('${tasks.length} görev'),
                              color: const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (state.isLoading && tasks.isEmpty)
                            const _QueueLoadingCard()
                          else if (state.errorMessage != null && tasks.isEmpty)
                            _QueueErrorCard(
                              message: state.errorMessage!,
                              onRetry: _refresh,
                            )
                          else if (tasks.isEmpty)
                            const _QueueEmptyCard()
                          else
                            ...tasks.map(
                              (task) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _PickingTaskCard(
                                  task: task,
                                  dateFormat: _dateFormat,
                                  onTap: () => _openTask(task),
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueOrb extends StatelessWidget {
  const _QueueOrb({required this.size, required this.colors});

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
        gradient: isPrimary ? AppGradients.primary : null,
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

class _QueueHero extends StatelessWidget {
  const _QueueHero({
    required this.pendingCount,
    required this.inProgressCount,
    required this.completedCount,
    required this.urgentCount,
  });

  final int pendingCount;
  final int inProgressCount;
  final int completedCount;
  final int urgentCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1D4ED8), Color(0xFF2563EB)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.28),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                ),
                child: const Icon(
                  Icons.playlist_add_check_circle_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('Toplama kuyruğu'),
                      style: AppTextStyles.heading2.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t(
                        'Depo ekibinin hangi göreve önce dokunacağını tek yüzeyde netleştir.',
                      ),
                      style: AppTextStyles.body.copyWith(
                        color: Colors.white.withValues(alpha: 0.84),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeroMetric(label: AppStrings.t('Bekleyen'), value: '$pendingCount'),
              _HeroMetric(label: AppStrings.t('Süreçte'), value: '$inProgressCount'),
              _HeroMetric(label: AppStrings.t('Tamamlandı'), value: '$completedCount'),
              _HeroMetric(label: AppStrings.t('Acil'), value: '$urgentCount'),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: AppTextStyles.heading3.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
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
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                style: AppTextStyles.small.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(title, style: AppTextStyles.heading3),
              const SizedBox(height: 6),
              Text(subtitle, style: AppTextStyles.bodySecondary),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

class _TinyBadge extends StatelessWidget {
  const _TinyBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PickingTaskCard extends StatelessWidget {
  const _PickingTaskCard({
    required this.task,
    required this.dateFormat,
    required this.onTap,
  });

  final PickingTask task;
  final DateFormat dateFormat;
  final VoidCallback onTap;

  Color get _priorityTone {
    switch (task.priority) {
      case PickingPriority.normal:
        return const Color(0xFF475569);
      case PickingPriority.high:
        return const Color(0xFFF97316);
      case PickingPriority.urgent:
        return const Color(0xFFDC2626);
    }
  }

  Color get _statusTone {
    switch (task.status) {
      case PickingStatus.pending:
        return const Color(0xFF2563EB);
      case PickingStatus.inProgress:
        return const Color(0xFFF97316);
      case PickingStatus.completed:
        return AppColors.secondary;
    }
  }

  String get _statusLabel {
    switch (task.status) {
      case PickingStatus.pending:
        return AppStrings.t('Toplanacak');
      case PickingStatus.inProgress:
        return AppStrings.t('Toplanıyor');
      case PickingStatus.completed:
        return AppStrings.t('Tamamlandı');
    }
  }

  @override
  Widget build(BuildContext context) {
    final channelColor = _priorityTone;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.98),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _statusTone.withValues(alpha: 0.12)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: channelColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.inventory_2_rounded,
                  color: channelColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.orderId,
                            style: AppTextStyles.heading3.copyWith(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _TinyBadge(label: _statusLabel, color: _statusTone),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      task.customerName,
                      style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _TagPill(label: task.channelName, color: channelColor),
                        _TagPill(
                          label:
                              '${task.totalLines} ${AppStrings.t('kalem')} · ${task.totalQuantity} ${AppStrings.t('adet')}',
                          color: const Color(0xFF475569),
                        ),
                        if (task.dueAt != null)
                          _TagPill(
                            label: AppStrings.t(
                              'Son toplama: ${dateFormat.format(task.dueAt!)}',
                            ),
                            color: const Color(0xFF2563EB),
                          ),
                      ],
                    ),
                    if ((task.assignedTo ?? '').isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        task.assignedTo!,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _statusTone.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: _statusTone,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.color});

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
      child: Text(
        label,
        style: AppTextStyles.small.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _QueueLoadingCard extends StatelessWidget {
  const _QueueLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}

class _QueueErrorCard extends StatelessWidget {
  const _QueueErrorCard({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, size: 42),
          const SizedBox(height: 12),
          Text(
            AppStrings.t('Toplama kuyruğu yüklenemedi'),
            style: AppTextStyles.heading3,
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.t(message),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => onRetry(),
            child: Text(AppStrings.t('Tekrar dene')),
          ),
        ],
      ),
    );
  }
}

class _QueueEmptyCard extends StatelessWidget {
  const _QueueEmptyCard();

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
          const Icon(Icons.inventory_2_outlined, size: 48),
          const SizedBox(height: 12),
          Text(
            AppStrings.t('Toplanacak sipariş yok'),
            style: AppTextStyles.heading3,
          ),
        ],
      ),
    );
  }
}
