import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/shipping/application/shipping_controller.dart';
import 'package:marketplace_ops/features/shipping/infrastructure/models/shipment.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class ShippingCenterScreen extends ConsumerStatefulWidget {
  const ShippingCenterScreen({super.key});

  @override
  ConsumerState<ShippingCenterScreen> createState() =>
      _ShippingCenterScreenState();
}

class _ShippingCenterScreenState extends ConsumerState<ShippingCenterScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  DateFormat get _dateFormat =>
      DateFormat('dd MMM, HH:mm', AppStrings.dateLocale);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(shippingControllerProvider.notifier).loadShipments();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    return ref.read(shippingControllerProvider.notifier).loadShipments();
  }

  Future<void> _openShipment(Shipment shipment) async {
    await context.pushNamed(
      'shipment-detail',
      pathParameters: {'id': shipment.id},
      extra: shipment,
    );

    if (!mounted) return;
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final canManageShipping = authState.hasPermission(
      AppPermission.manageShipping,
    );
    final state = ref.watch(shippingControllerProvider);
    final controller = ref.read(shippingControllerProvider.notifier);
    final shipments = state.shipments;
    final stats = _ShippingStats.from(state.stats, shipments);

    if (state.isLoading && shipments.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: const SafeArea(child: _ShippingLoadingState()),
      );
    }

    if (state.errorMessage != null && shipments.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: SafeArea(
          child: _ShippingErrorState(
            message: state.errorMessage!,
            onRetry: _refresh,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      floatingActionButton: canManageShipping
          ? FloatingActionButton.extended(
              onPressed: () => _showBulkActionsSheet(context),
              backgroundColor: AppColors.statusShipping,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.auto_awesome_mosaic_rounded),
              label: Text(
                AppStrings.t('Toplu işlem'),
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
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
              top: -120,
              right: -80,
              child: _BackgroundOrb(
                size: 260,
                colors: [Color(0x3314B8A6), Color(0x0014B8A6)],
              ),
            ),
            const Positioned(
              top: 220,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x222563EB), Color(0x002563EB)],
              ),
            ),
            RefreshIndicator(
              color: AppColors.statusShipping,
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverSafeArea(
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed([
                          _TopBar(
                            isRefreshing:
                                state.isLoading && shipments.isNotEmpty,
                            onRefresh: _refresh,
                            onFilterTap: () => _showFilterBottomSheet(context),
                          ),
                          const SizedBox(height: 22),
                          _HeroCard(
                            stats: stats,
                            hasFilters:
                                state.selectedStatus != null ||
                                state.selectedCarrier != null ||
                                state.searchQuery.trim().isNotEmpty,
                          ),
                          if (state.errorMessage != null &&
                              shipments.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _InlineIssueBanner(
                              message:
                                  'Son yenilemede sorun oluştu. Son kargo kayıtları gösteriliyor.',
                              onRetry: _refresh,
                            ),
                          ],
                          const SizedBox(height: 20),
                          _SignalStrip(stats: stats),
                          const SizedBox(height: 22),
                          _SearchPanel(
                            searchController: _searchController,
                            searchQuery: state.searchQuery,
                            onChanged: controller.setSearchQuery,
                            onClear: () {
                              _searchController.clear();
                              controller.setSearchQuery('');
                            },
                          ),
                          const SizedBox(height: 14),
                          _StatusChipRow(
                            selectedStatus: state.selectedStatus,
                            onChanged: controller.setStatusFilter,
                          ),
                          const SizedBox(height: 14),
                          _CarrierSummaryRow(
                            selectedCarrier: state.selectedCarrier,
                            onClear: state.selectedCarrier == null
                                ? null
                                : controller.clearFilters,
                          ),
                          const SizedBox(height: 24),
                          const _SectionHeader(
                            eyebrow: 'CANLI SEVKİYAT',
                            title: 'Kargo görünümü',
                            subtitle:
                                'Kargo firması, durum, müşteri ve takip bilgisi her kartta birlikte görünür.',
                          ),
                          const SizedBox(height: 14),
                          if (shipments.isEmpty)
                            const _EmptyState()
                          else
                            ...shipments.map(
                              (shipment) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _ShipmentCard(
                                  shipment: shipment,
                                  dateFormat: _dateFormat,
                                  onTap: () => _openShipment(shipment),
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

  Future<void> _showFilterBottomSheet(BuildContext parentContext) async {
    final controller = ref.read(shippingControllerProvider.notifier);
    final state = ref.read(shippingControllerProvider);

    await showModalBottomSheet<void>(
      context: parentContext,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    AppStrings.t('Kargo firması filtreleri'),
                    style: AppTextStyles.heading3.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.t(
                      'Sadece belirli taşıyıcıların kayıtlarını görmek için seçim yap.',
                    ),
                    style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CargoCompany.values.map((carrier) {
                      final selected = state.selectedCarrier == carrier;
                      final color = _carrierColor(carrier);
                      return _ChoiceChipCard(
                        label: carrier.displayName,
                        color: color,
                        isSelected: selected,
                        onTap: () {
                          controller.setCarrierFilter(
                            selected ? null : carrier,
                          );
                          Navigator.of(context).pop();
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  if (state.selectedCarrier != null)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          controller.setCarrierFilter(null);
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          AppStrings.t('Taşıyıcı filtresini temizle'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showBulkActionsSheet(BuildContext context) async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageShipping)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageShipping,
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.t('Toplu kargo aksiyonları'),
                  style: AppTextStyles.heading2.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.t(
                    'Bu alan sonraki fazda toplu etiket ve toplu durum akışları için kullanılacak.',
                  ),
                  style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ShippingStats {
  const _ShippingStats({
    required this.pending,
    required this.labelCreated,
    required this.inTransit,
    required this.delivered,
    required this.returned,
    required this.cancelled,
    required this.total,
  });

  final int pending;
  final int labelCreated;
  final int inTransit;
  final int delivered;
  final int returned;
  final int cancelled;
  final int total;

  factory _ShippingStats.from(
    Map<String, int> stats,
    List<Shipment> shipments,
  ) {
    int pick(String key, ShipmentStatus status) {
      final fromState = stats[key];
      if (fromState != null) return fromState;
      return shipments.where((shipment) => shipment.status == status).length;
    }

    return _ShippingStats(
      pending: pick('pending', ShipmentStatus.pending),
      labelCreated: pick('labelCreated', ShipmentStatus.labelCreated),
      inTransit:
          pick('inTransit', ShipmentStatus.inTransit) +
          shipments
              .where((shipment) => shipment.status == ShipmentStatus.pickedUp)
              .length,
      delivered: pick('delivered', ShipmentStatus.delivered),
      returned: pick('returned', ShipmentStatus.returned),
      cancelled: pick('cancelled', ShipmentStatus.cancelled),
      total: stats['total'] ?? shipments.length,
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.isRefreshing,
    required this.onRefresh,
    required this.onFilterTap,
  });

  final bool isRefreshing;
  final Future<void> Function() onRefresh;
  final VoidCallback onFilterTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t('Kargo Merkezi'),
                style: AppTextStyles.heading1.copyWith(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.t(
                  'Sevkiyat akışını, taşıyıcı yükünü ve teslim baskısını tek ekranda yönet.',
                ),
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textSecondary.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _ActionButton(icon: Icons.filter_alt_rounded, onTap: onFilterTap),
        const SizedBox(width: 8),
        _ActionButton(
          icon: isRefreshing ? Icons.sync_rounded : Icons.refresh_rounded,
          onTap: isRefreshing ? null : () => onRefresh(),
          isSpinning: isRefreshing,
          isPrimary: true,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
    this.isSpinning = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool isPrimary;
  final bool isSpinning;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: isPrimary
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.statusShipping, Color(0xFF0D9488)],
              )
            : null,
        color: isPrimary ? null : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPrimary ? Colors.transparent : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color:
                (isPrimary ? AppColors.statusShipping : const Color(0xFF0F172A))
                    .withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onTap,
        icon: AnimatedRotation(
          turns: isSpinning ? 1 : 0,
          duration: const Duration(milliseconds: 900),
          child: Icon(
            icon,
            color: isPrimary ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.stats, required this.hasFilters});

  final _ShippingStats stats;
  final bool hasFilters;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF052E2B), Color(0xFF0F766E), Color(0xFF14B8A6)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppColors.statusShipping.withValues(alpha: 0.28),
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
                  AppStrings.t('SHIPMENT COMMAND'),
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
                AppStrings.t(
                  'Teslim baskısı ve kargo dağılımı tek bakışta görünsün.',
                ),
                style: AppTextStyles.heading2.copyWith(
                  color: Colors.white,
                  fontSize: 26,
                  height: 1.08,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                AppStrings.t(
                  'Bekleyen etiketler, yoldaki gönderiler ve tamamlanan akışları üst blokta topla.',
                ),
                style: AppTextStyles.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _HeroMetric(
                      label: 'Toplam',
                      value: '${stats.total}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Bekleyen',
                      value: '${stats.pending}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Yolda',
                      value: '${stats.inTransit}',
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
                child: Row(
                  children: [
                    Text(
                      AppStrings.t(
                        'Teslim: ${stats.delivered} · İade: ${stats.returned} · İptal: ${stats.cancelled}',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      AppStrings.t(
                        hasFilters ? 'Filtre aktif' : 'Canlı görünüm',
                      ),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.74),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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

class _SignalStrip extends StatelessWidget {
  const _SignalStrip({required this.stats});

  final _ShippingStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SignalCard(
            label: 'Etiket',
            value: '${stats.labelCreated}',
            color: AppColors.statusPreparing,
            icon: Icons.label_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SignalCard(
            label: 'Teslim',
            value: '${stats.delivered}',
            color: AppColors.statusDelivered,
            icon: Icons.check_circle_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SignalCard(
            label: 'İade/İptal',
            value: '${stats.returned + stats.cancelled}',
            color: AppColors.statusCancelled,
            icon: Icons.assignment_return_rounded,
          ),
        ),
      ],
    );
  }
}

class _SignalCard extends StatelessWidget {
  const _SignalCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: AppTextStyles.heading2.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _SearchPanel extends StatelessWidget {
  const _SearchPanel({
    required this.searchController,
    required this.searchQuery,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: TextField(
        controller: searchController,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: AppStrings.t('Sipariş no, takip no veya müşteri ara'),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.statusShipping,
          ),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded),
                )
              : null,
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(
              color: AppColors.statusShipping,
              width: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChipRow extends StatelessWidget {
  const _StatusChipRow({required this.selectedStatus, required this.onChanged});

  final ShipmentStatus? selectedStatus;
  final ValueChanged<ShipmentStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = [
      (null, 'Tümü', AppColors.statusShipping),
      (ShipmentStatus.pending, 'Bekleyen', AppColors.statusNew),
      (ShipmentStatus.labelCreated, 'Etiket', AppColors.statusPreparing),
      (ShipmentStatus.inTransit, 'Yolda', AppColors.statusShipping),
      (ShipmentStatus.delivered, 'Teslim', AppColors.statusDelivered),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options
          .map(
            (option) => _ChoiceChipCard(
              label: option.$2,
              color: option.$3,
              isSelected: selectedStatus == option.$1,
              onTap: () => onChanged(option.$1),
            ),
          )
          .toList(),
    );
  }
}

class _ChoiceChipCard extends StatelessWidget {
  const _ChoiceChipCard({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: isSelected ? color : AppColors.border),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: isSelected ? Colors.white : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _CarrierSummaryRow extends StatelessWidget {
  const _CarrierSummaryRow({required this.selectedCarrier, this.onClear});

  final CargoCompany? selectedCarrier;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    if (selectedCarrier == null) return const SizedBox.shrink();

    final color = _carrierColor(selectedCarrier!);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Icon(Icons.local_shipping_rounded, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppStrings.t(
                'Taşıyıcı filtresi: ${selectedCarrier!.displayName}',
              ),
              style: AppTextStyles.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (onClear != null)
            TextButton(
              onPressed: onClear,
              child: Text(AppStrings.t('Temizle')),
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
            color: AppColors.statusShipping,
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

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({
    required this.shipment,
    required this.dateFormat,
    required this.onTap,
  });

  final Shipment shipment;
  final DateFormat dateFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(shipment.status);
    final carrierColor = _carrierColor(shipment.carrier);
    final trackingNumber = shipment.trackingNumber ?? 'Takip no yok';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.98),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: statusColor.withValues(alpha: 0.12)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CarrierBadge(
                  carrier: shipment.carrier,
                  carrierColor: carrierColor,
                  accentColor: statusColor,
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  shipment.orderNo,
                                  style: AppTextStyles.heading3.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  shipment.carrier.displayName,
                                  style: AppTextStyles.caption.copyWith(
                                    color: carrierColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          _StatusBadge(
                            label: shipment.status.displayName,
                            color: statusColor,
                            icon: _statusIcon(shipment.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MetaPill(
                            label: shipment.customerName ?? 'Müşteri yok',
                            icon: Icons.person_outline_rounded,
                          ),
                          _MetaPill(
                            label: dateFormat.format(shipment.createdAt),
                            icon: Icons.schedule_rounded,
                          ),
                          if (shipment.weight != null)
                            _MetaPill(
                              label: '${shipment.weight} kg',
                              icon: Icons.scale_rounded,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppStrings.t('Takip numarası'),
                                    style: AppTextStyles.small.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    trackingNumber,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            if ((shipment.labelUrl ?? '').isNotEmpty)
                              _MiniDownloadBadge(color: carrierColor),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.16),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withValues(alpha: 0.08),
                        blurRadius: 14,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: statusColor,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CarrierBadge extends StatelessWidget {
  const _CarrierBadge({
    required this.carrier,
    required this.carrierColor,
    required this.accentColor,
  });

  final CargoCompany carrier;
  final Color carrierColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            carrierColor.withValues(alpha: 0.2),
            accentColor.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: carrierColor.withValues(alpha: 0.14)),
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_carrierIcon(carrier), color: carrierColor, size: 19),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: accentColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.small.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniDownloadBadge extends StatelessWidget {
  const _MiniDownloadBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(Icons.download_rounded, size: 18, color: color),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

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
              color: AppColors.statusShipping.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.local_shipping_rounded,
              color: AppColors.statusShipping,
              size: 34,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            AppStrings.t('Bu görünümde kargo kaydı yok'),
            textAlign: TextAlign.center,
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Durum veya taşıyıcı filtresini temizleyerek daha geniş sonuç görebilirsin.',
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _ShippingLoadingState extends StatelessWidget {
  const _ShippingLoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        SizedBox(height: 8),
        _LoadingBar(widthFactor: 0.36, height: 18),
        SizedBox(height: 20),
        _LoadingBox(height: 220),
        SizedBox(height: 18),
        _LoadingBox(height: 118),
        SizedBox(height: 18),
        _LoadingBox(height: 168),
        SizedBox(height: 12),
        _LoadingBox(height: 168),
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

class _ShippingErrorState extends StatelessWidget {
  const _ShippingErrorState({required this.message, required this.onRetry});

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
                AppStrings.t('Kargo verisi alınamadı'),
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

Color _statusColor(ShipmentStatus status) {
  switch (status) {
    case ShipmentStatus.pending:
      return AppColors.statusNew;
    case ShipmentStatus.labelCreated:
      return AppColors.statusPreparing;
    case ShipmentStatus.pickedUp:
    case ShipmentStatus.inTransit:
      return AppColors.statusShipping;
    case ShipmentStatus.delivered:
      return AppColors.statusDelivered;
    case ShipmentStatus.returned:
    case ShipmentStatus.cancelled:
      return AppColors.statusCancelled;
  }
}

IconData _statusIcon(ShipmentStatus status) {
  switch (status) {
    case ShipmentStatus.pending:
      return Icons.schedule_rounded;
    case ShipmentStatus.labelCreated:
      return Icons.label_rounded;
    case ShipmentStatus.pickedUp:
      return Icons.inventory_rounded;
    case ShipmentStatus.inTransit:
      return Icons.local_shipping_rounded;
    case ShipmentStatus.delivered:
      return Icons.check_circle_rounded;
    case ShipmentStatus.returned:
      return Icons.assignment_return_rounded;
    case ShipmentStatus.cancelled:
      return Icons.cancel_rounded;
  }
}

Color _carrierColor(CargoCompany carrier) {
  switch (carrier) {
    case CargoCompany.mng:
      return const Color(0xFFFF6B35);
    case CargoCompany.yurtici:
      return const Color(0xFFE63946);
    case CargoCompany.aras:
      return const Color(0xFF1D3557);
    case CargoCompany.ptt:
      return const Color(0xFFF77F00);
    case CargoCompany.trendyolExpress:
      return AppColors.channelTrendyol;
    case CargoCompany.hepsijet:
      return AppColors.channelHepsiburada;
    default:
      return AppColors.textSecondary;
  }
}

IconData _carrierIcon(CargoCompany carrier) {
  switch (carrier) {
    case CargoCompany.mng:
      return Icons.local_shipping_rounded;
    case CargoCompany.yurtici:
      return Icons.inventory_2_rounded;
    case CargoCompany.aras:
      return Icons.outbox_rounded;
    case CargoCompany.ptt:
      return Icons.markunread_mailbox_rounded;
    case CargoCompany.trendyolExpress:
      return Icons.flash_on_rounded;
    case CargoCompany.hepsijet:
      return Icons.bolt_rounded;
    default:
      return Icons.local_shipping_rounded;
  }
}
