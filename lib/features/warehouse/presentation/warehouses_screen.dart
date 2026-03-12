import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/warehouse/application/warehouse_network_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/warehouse_overview.dart';
import 'package:marketplace_ops/features/warehouse/presentation/picking_queue_screen.dart';
import 'package:marketplace_ops/features/warehouse/presentation/stock_count_screen.dart';
import 'package:marketplace_ops/features/warehouse/presentation/warehouse_create_sheet.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class WarehousesScreen extends ConsumerStatefulWidget {
  const WarehousesScreen({super.key});

  @override
  ConsumerState<WarehousesScreen> createState() => _WarehousesScreenState();
}

class _WarehousesScreenState extends ConsumerState<WarehousesScreen> {
  bool _isCreatingWarehouse = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(warehouseNetworkControllerProvider.notifier).load(),
    );
  }

  Future<void> _refresh() {
    return ref.read(warehouseNetworkControllerProvider.notifier).load();
  }

  Future<void> _createWarehouse() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageWarehouses)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageWarehouses,
      );
      return;
    }

    final payload = await showWarehouseCreateSheet(context);
    if (!mounted || payload == null) return;

    setState(() => _isCreatingWarehouse = true);
    final created = await ref
        .read(warehouseNetworkControllerProvider.notifier)
        .createWarehouse(
          code: payload.code,
          name: payload.name,
          warehouseType: payload.warehouseType,
          city: payload.city,
          country: payload.country,
          address: payload.address,
          isDefault: payload.isDefault,
        );

    if (!mounted) return;
    setState(() => _isCreatingWarehouse = false);

    if (created == null) {
      final message =
          ref.read(warehouseNetworkControllerProvider).errorMessage ??
          AppStrings.t('Depo kaydedilemedi');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t('${created.name} deposu ve ilk lokasyonu oluşturuldu.'),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final canManageWarehouses = authState.hasPermission(
      AppPermission.manageWarehouses,
    );
    final canPerformPicking = authState.hasPermission(
      AppPermission.performPicking,
    );
    final canPerformStockCount = authState.hasPermission(
      AppPermission.performStockCount,
    );
    final state = ref.watch(warehouseNetworkControllerProvider);
    final warehouses = state.warehouses;
    final totalOnHand = warehouses.fold<int>(
      0,
      (sum, warehouse) => sum + warehouse.onHand,
    );
    final totalAvailable = warehouses.fold<int>(
      0,
      (sum, warehouse) => sum + warehouse.available,
    );
    final totalReserved = warehouses.fold<int>(
      0,
      (sum, warehouse) => sum + warehouse.reserved,
    );
    final totalBins = warehouses.fold<int>(
      0,
      (sum, warehouse) => sum + warehouse.binCount,
    );
    final lowStockSignals = warehouses.fold<int>(
      0,
      (sum, warehouse) => sum + warehouse.lowStockCount,
    );
    final activeWarehouses = warehouses.where((item) => item.isActive).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF4F7FB), Color(0xFFFFFFFF)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -100,
              right: -40,
              child: _WarehouseOrb(
                size: 220,
                colors: [Color(0x3310B981), Color(0x0010B981)],
              ),
            ),
            const Positioned(
              top: 240,
              left: -70,
              child: _WarehouseOrb(
                size: 180,
                colors: [Color(0x222563EB), Color(0x002563EB)],
              ),
            ),
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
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
                                icon: _isCreatingWarehouse
                                    ? Icons.hourglass_top_rounded
                                    : Icons.add_business_rounded,
                                onTap:
                                    !canManageWarehouses || _isCreatingWarehouse
                                    ? null
                                    : _createWarehouse,
                              ),
                              const SizedBox(width: 10),
                              _TopButton(
                                icon: Icons.refresh_rounded,
                                isPrimary: true,
                                onTap: () {
                                  ref
                                      .read(
                                        warehouseNetworkControllerProvider
                                            .notifier,
                                      )
                                      .load();
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _WarehouseHeroCard(
                            warehouseCount: warehouses.length,
                            activeWarehouseCount: activeWarehouses,
                            totalOnHand: totalOnHand,
                            totalAvailable: totalAvailable,
                            totalReserved: totalReserved,
                            totalBins: totalBins,
                            lowStockSignals: lowStockSignals,
                          ),
                          const SizedBox(height: 22),
                          _QuickActionsCard(
                            onPickingTap: () {
                              if (!canPerformPicking) {
                                showPermissionDeniedSnackBar(
                                  context,
                                  permission: AppPermission.performPicking,
                                );
                                return;
                              }

                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const PickingQueueScreen(),
                                ),
                              );
                            },
                            onCountTap: () {
                              if (!canPerformStockCount) {
                                showPermissionDeniedSnackBar(
                                  context,
                                  permission: AppPermission.performStockCount,
                                );
                                return;
                              }

                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const StockCountScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 24),
                          _SectionTitle(
                            eyebrow: AppStrings.t('Depo ağı'),
                            title: AppStrings.t('Depo portföyü'),
                            subtitle: AppStrings.t(
                              'Her depo için stok, rezerv, giriş ve transfer baskısını aynı akışta izle.',
                            ),
                            trailing: _TinyBadge(
                              label: AppStrings.t(
                                '${warehouses.length} depo görünür',
                              ),
                              color: const Color(0xFF0F766E),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (state.isLoading && warehouses.isEmpty)
                            const _WarehouseLoadingState()
                          else if (state.errorMessage != null &&
                              warehouses.isEmpty)
                            _WarehouseErrorCard(
                              message: state.errorMessage!,
                              onRetry: () => ref
                                  .read(
                                    warehouseNetworkControllerProvider.notifier,
                                  )
                                  .load(),
                            )
                          else if (warehouses.isEmpty)
                            _WarehouseEmptyCard(
                              onAddWarehouse: _createWarehouse,
                            )
                          else
                            ...warehouses.map(
                              (warehouse) => Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: _WarehouseCard(warehouse: warehouse),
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

class _WarehouseOrb extends StatelessWidget {
  const _WarehouseOrb({required this.size, required this.colors});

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
  const _TopButton({
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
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
        boxShadow: [
          BoxShadow(
            color: (isPrimary ? AppColors.secondary : AppColors.textPrimary)
                .withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(
          icon,
          color: onTap == null
              ? AppColors.textSecondary
              : (isPrimary ? Colors.white : AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _WarehouseHeroCard extends StatelessWidget {
  const _WarehouseHeroCard({
    required this.warehouseCount,
    required this.activeWarehouseCount,
    required this.totalOnHand,
    required this.totalAvailable,
    required this.totalReserved,
    required this.totalBins,
    required this.lowStockSignals,
  });

  final int warehouseCount;
  final int activeWarehouseCount;
  final int totalOnHand;
  final int totalAvailable;
  final int totalReserved;
  final int totalBins;
  final int lowStockSignals;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF062A2A), Color(0xFF0F766E), Color(0xFF10B981)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.26),
            blurRadius: 32,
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
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: const Icon(
                  Icons.warehouse_rounded,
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
                      AppStrings.t('Depo merkezi'),
                      style: AppTextStyles.heading2.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t(
                        'Çoklu depo stoğunu, rezervleri ve tedarik baskısını tek yüzeyde tut.',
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
              _HeroPill(
                icon: Icons.apartment_rounded,
                label: AppStrings.t('$warehouseCount depo'),
              ),
              _HeroPill(
                icon: Icons.verified_rounded,
                label: AppStrings.t('$activeWarehouseCount aktif'),
              ),
              _HeroPill(
                icon: Icons.grid_view_rounded,
                label: AppStrings.t('$totalBins lokasyon'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  label: AppStrings.t('Toplam stok'),
                  value: '$totalOnHand',
                ),
              ),
              Expanded(
                child: _HeroStat(
                  label: AppStrings.t('Kullanılabilir'),
                  value: '$totalAvailable',
                ),
              ),
              Expanded(
                child: _HeroStat(
                  label: AppStrings.t('Rezerve'),
                  value: '$totalReserved',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InlineSignalRow(
            items: [
              _SignalItem(
                icon: Icons.warning_amber_rounded,
                label: AppStrings.t('Düşük stok'),
                value: '$lowStockSignals',
                color: const Color(0xFFF59E0B),
              ),
              _SignalItem(
                icon: Icons.local_shipping_rounded,
                label: AppStrings.t('Transfer'),
                value: AppStrings.t('Canlı'),
                color: const Color(0xFF2563EB),
              ),
              _SignalItem(
                icon: Icons.shopping_cart_checkout_rounded,
                label: AppStrings.t('Satın alma'),
                value: AppStrings.t('Açık'),
                color: const Color(0xFF14B8A6),
              ),
            ],
          ),
        ],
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
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppTextStyles.body.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.heading2.copyWith(
            color: Colors.white,
            fontSize: 26,
          ),
        ),
      ],
    );
  }
}

class _InlineSignalRow extends StatelessWidget {
  const _InlineSignalRow({required this.items});

  final List<_SignalItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: items
          .map(
            (item) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.icon, size: 16, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    item.label,
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.value,
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _SignalItem {
  const _SignalItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.onPickingTap,
    required this.onCountTap,
  });

  final VoidCallback onPickingTap;
  final VoidCallback onCountTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.t('Depo aksiyonları'), style: AppTextStyles.heading3),
          const SizedBox(height: 6),
          Text(
            AppStrings.t('Toplama ve sayım akışına doğrudan bu merkezden geç.'),
            style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: Icons.playlist_add_check_circle_rounded,
                  label: AppStrings.t('Toplama kuyruğu'),
                  color: const Color(0xFF2563EB),
                  onTap: onPickingTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  icon: Icons.fact_check_rounded,
                  label: AppStrings.t('Stok sayım'),
                  color: const Color(0xFF10B981),
                  onTap: onCountTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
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
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(title, style: AppTextStyles.heading1.copyWith(fontSize: 22)),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: AppTextStyles.bodySecondary.copyWith(height: 1.5),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 14), trailing!],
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
        border: Border.all(color: color.withValues(alpha: 0.18)),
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

class _WarehouseCard extends StatelessWidget {
  const _WarehouseCard({required this.warehouse});

  final WarehouseOverview warehouse;

  Color get _accent {
    switch (warehouse.warehouseType) {
      case 'returns':
        return const Color(0xFF7C3AED);
      case 'overflow':
        return const Color(0xFFF97316);
      case 'third_party':
        return const Color(0xFF2563EB);
      case 'storefront':
        return const Color(0xFF0891B2);
      case 'fulfillment':
      default:
        return const Color(0xFF10B981);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _accent.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(Icons.warehouse_rounded, color: _accent, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            warehouse.name,
                            style: AppTextStyles.heading3,
                          ),
                        ),
                        if (warehouse.isDefault) ...[
                          const SizedBox(width: 8),
                          _TinyBadge(
                            label: AppStrings.t('Varsayılan'),
                            color: _accent,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t('${warehouse.code} · ${warehouse.city}'),
                      style: AppTextStyles.bodySecondary,
                    ),
                  ],
                ),
              ),
              _TinyBadge(
                label: warehouse.isActive
                    ? AppStrings.t('Aktif')
                    : AppStrings.t('Pasif'),
                color: warehouse.isActive
                    ? const Color(0xFF10B981)
                    : AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _InlineStat(
                icon: Icons.inventory_2_rounded,
                label: AppStrings.t('Stok'),
                value: '${warehouse.onHand}',
                color: _accent,
              ),
              _InlineStat(
                icon: Icons.check_circle_rounded,
                label: AppStrings.t('Kullanılabilir'),
                value: '${warehouse.available}',
                color: const Color(0xFF10B981),
              ),
              _InlineStat(
                icon: Icons.lock_clock_rounded,
                label: AppStrings.t('Rezerve'),
                value: '${warehouse.reserved}',
                color: const Color(0xFF2563EB),
              ),
              _InlineStat(
                icon: Icons.south_west_rounded,
                label: AppStrings.t('Giriş'),
                value: '${warehouse.inbound}',
                color: const Color(0xFF0891B2),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MiniMetric(
                  label: AppStrings.t('Lokasyon'),
                  value: '${warehouse.binCount}',
                ),
              ),
              Expanded(
                child: _MiniMetric(
                  label: AppStrings.t('SKU'),
                  value: '${warehouse.productCount}',
                ),
              ),
              Expanded(
                child: _MiniMetric(
                  label: AppStrings.t('Düşük stok'),
                  value: '${warehouse.lowStockCount}',
                  valueColor: warehouse.lowStockCount > 0
                      ? const Color(0xFFF59E0B)
                      : AppColors.textPrimary,
                ),
              ),
              Expanded(
                child: _MiniMetric(
                  label: AppStrings.t('Transfer'),
                  value: '${warehouse.transferInFlightCount}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            warehouse.address,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          if (warehouse.bins.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: warehouse.bins
                  .take(4)
                  .map(
                    (bin) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        AppStrings.t(
                          '${bin.code} · ${bin.zone.isEmpty ? bin.name : bin.zone}',
                        ),
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            '$label $value',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.heading3.copyWith(
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _WarehouseLoadingState extends StatelessWidget {
  const _WarehouseLoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class _WarehouseErrorCard extends StatelessWidget {
  const _WarehouseErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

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
            AppStrings.t('Depo verisi alınamadı'),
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
            onPressed: onRetry,
            child: Text(AppStrings.t('Tekrar dene')),
          ),
        ],
      ),
    );
  }
}

class _WarehouseEmptyCard extends StatelessWidget {
  const _WarehouseEmptyCard({required this.onAddWarehouse});

  final VoidCallback onAddWarehouse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.warehouse_outlined, size: 48),
          const SizedBox(height: 12),
          Text(
            AppStrings.t('Henüz depo görünmüyor'),
            style: AppTextStyles.heading3,
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.t(
              'Supabase tarafında warehouses ve inventory_balances kayıtları oluştuğunda bu ekran otomatik dolacak.',
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onAddWarehouse,
            icon: const Icon(Icons.add_business_rounded),
            label: Text(AppStrings.t('Depo ekle')),
          ),
        ],
      ),
    );
  }
}
