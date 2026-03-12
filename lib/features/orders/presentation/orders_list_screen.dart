import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/orders/application/orders_controller.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order_status.dart';
import 'package:marketplace_ops/features/orders/presentation/order_detail_screen.dart';

enum OrdersListMode { all, shipping, cancelled, returns }

class OrdersListScreen extends ConsumerStatefulWidget {
  const OrdersListScreen({super.key, this.mode = OrdersListMode.all});

  final OrdersListMode mode;

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen> {
  final _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  );
  DateFormat get _dateFormat =>
      DateFormat('dd MMM, HH:mm', AppStrings.dateLocale);
  final _searchController = TextEditingController();

  String _searchQuery = '';
  bool _showAllDates = false;
  OrderStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadOrders);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() {
    return ref.read(ordersControllerProvider.notifier).loadOrders();
  }

  Future<void> _openOrder(Order order) async {
    final shouldRefresh = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
    );

    if (!mounted) return;
    if (shouldRefresh == true) {
      await _loadOrders();
    }
  }

  List<Order> _sortedOrders(List<Order> orders) {
    final sorted = [...orders];
    sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  Set<OrderStatus>? _allowedStatusesForMode() {
    switch (widget.mode) {
      case OrdersListMode.all:
        return null;
      case OrdersListMode.shipping:
        return {OrderStatus.shipped, OrderStatus.reshipment};
      case OrdersListMode.cancelled:
        return {OrderStatus.cancelled};
      case OrdersListMode.returns:
        return {OrderStatus.returned};
    }
  }

  List<Order> _filterOrders(List<Order> orders) {
    final sorted = _sortedOrders(orders);
    final sixMonthsAgo = DateTime.now().subtract(const Duration(days: 180));
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    final allowedStatuses = _allowedStatusesForMode();

    return sorted.where((order) {
      final orderStatus = OrderStatusX.fromString(order.status);
      final orderNo = order.orderNo.toLowerCase();
      final customer = order.customerName.toLowerCase();
      final channel = order.channel.toLowerCase();
      final firstItem = order.items.isEmpty
          ? ''
          : order.items.first.name.toLowerCase();

      final matchesSearch =
          normalizedQuery.isEmpty ||
          orderNo.contains(normalizedQuery) ||
          customer.contains(normalizedQuery) ||
          channel.contains(normalizedQuery) ||
          firstItem.contains(normalizedQuery);

      final matchesMode =
          allowedStatuses == null || allowedStatuses.contains(orderStatus);
      final matchesStatus =
          _selectedStatus == null || orderStatus == _selectedStatus;

      final ignoreDateWindow =
          normalizedQuery.isNotEmpty && orderNo.contains(normalizedQuery);
      final withinSixMonths =
          order.createdAt.isAfter(sixMonthsAgo) ||
          order.createdAt.isAtSameMomentAs(sixMonthsAgo);

      return matchesSearch &&
          matchesMode &&
          matchesStatus &&
          (_showAllDates || withinSixMonths || ignoreDateWindow);
    }).toList();
  }

  Map<OrderStatus, int> _countByStatus(List<Order> orders) {
    final counts = {for (final status in OrderStatus.values) status: 0};

    for (final order in orders) {
      final status = OrderStatusX.fromString(order.status);
      counts[status] = (counts[status] ?? 0) + 1;
    }

    return counts;
  }

  int _todayCount(List<Order> orders) {
    final now = DateTime.now();
    return orders.where((order) {
      final createdAt = order.createdAt;
      return createdAt.year == now.year &&
          createdAt.month == now.month &&
          createdAt.day == now.day;
    }).length;
  }

  double _sumTotal(Iterable<Order> orders) {
    return orders.fold<double>(0, (sum, order) => sum + order.total);
  }

  _ModeConfig _modeConfig() {
    switch (widget.mode) {
      case OrdersListMode.shipping:
        return const _ModeConfig(
          title: 'Kargo aşamasındakiler',
          eyebrow: 'SEVKİYAT HATTI',
          subtitle:
              'Taşıma ve yeniden gönderim akışındaki siparişleri tek ekranda sıkı şekilde yönet.',
          emptyMessage: 'Kargo aşamasında sipariş görünmüyor.',
          icon: Icons.local_shipping_rounded,
          startColor: Color(0xFF0F766E),
          endColor: Color(0xFF1D4ED8),
          accent: AppColors.statusShipping,
        );
      case OrdersListMode.cancelled:
        return const _ModeConfig(
          title: 'İptal edilenler',
          eyebrow: 'KAYIP KONTROLÜ',
          subtitle:
              'İptal siparişleri, kaybedilen gelir ve operasyonel kırılmaları aynı alanda izle.',
          emptyMessage: 'İptal edilmiş sipariş görünmüyor.',
          icon: Icons.cancel_rounded,
          startColor: Color(0xFFB91C1C),
          endColor: Color(0xFFEA580C),
          accent: AppColors.statusCancelled,
        );
      case OrdersListMode.returns:
        return const _ModeConfig(
          title: 'İade işlemleri',
          eyebrow: 'TERS LOJİSTİK',
          subtitle:
              'İade hareketlerini, geri dönüş baskısını ve işlem hacmini net biçimde takip et.',
          emptyMessage: 'İade işlemi görünmüyor.',
          icon: Icons.assignment_return_rounded,
          startColor: Color(0xFF6D28D9),
          endColor: Color(0xFF9333EA),
          accent: AppColors.statusReshipment,
        );
      case OrdersListMode.all:
        return const _ModeConfig(
          title: 'Tüm siparişler',
          eyebrow: 'GENEL AKIŞ',
          subtitle:
              'Sipariş akışının tamamını; yeni, işlenen, taşınan ve tamamlanan tüm hatlarıyla gör.',
          emptyMessage: 'Sipariş bulunamadı.',
          icon: Icons.inventory_2_rounded,
          startColor: Color(0xFF0F172A),
          endColor: Color(0xFF1D4ED8),
          accent: AppColors.primary,
        );
    }
  }

  List<_HeroStatData> _buildHeroStats(List<Order> visibleOrders) {
    final counts = _countByStatus(visibleOrders);
    final todayCount = _todayCount(visibleOrders);

    switch (widget.mode) {
      case OrdersListMode.shipping:
        return [
          _HeroStatData(
            label: 'Kargoda',
            value: '${counts[OrderStatus.shipped] ?? 0}',
          ),
          _HeroStatData(
            label: 'Yeniden gönderim',
            value: '${counts[OrderStatus.reshipment] ?? 0}',
          ),
          _HeroStatData(label: 'Bugün sevk', value: '$todayCount'),
        ];
      case OrdersListMode.cancelled:
        return [
          _HeroStatData(label: 'İptal kayıt', value: '${visibleOrders.length}'),
          _HeroStatData(
            label: 'İptal tutarı',
            value: _currencyFormat.format(_sumTotal(visibleOrders)),
          ),
          _HeroStatData(label: 'Bugün iptal', value: '$todayCount'),
        ];
      case OrdersListMode.returns:
        return [
          _HeroStatData(label: 'İade kayıt', value: '${visibleOrders.length}'),
          _HeroStatData(
            label: 'İade tutarı',
            value: _currencyFormat.format(_sumTotal(visibleOrders)),
          ),
          _HeroStatData(label: 'Bugün iade', value: '$todayCount'),
        ];
      case OrdersListMode.all:
        return [
          _HeroStatData(label: 'Görünen', value: '${visibleOrders.length}'),
          _HeroStatData(
            label: 'Bekleyen',
            value:
                '${(counts[OrderStatus.newOrder] ?? 0) + (counts[OrderStatus.preparing] ?? 0)}',
          ),
          _HeroStatData(
            label: 'Hacim',
            value: _currencyFormat.format(_sumTotal(visibleOrders)),
          ),
        ];
    }
  }

  List<_SignalData> _buildSignals(List<Order> visibleOrders) {
    final counts = _countByStatus(visibleOrders);

    switch (widget.mode) {
      case OrdersListMode.shipping:
        return [
          _SignalData(
            label: 'Kargoda',
            value: counts[OrderStatus.shipped] ?? 0,
            color: AppColors.statusShipping,
          ),
          _SignalData(
            label: 'Yeniden gönderim',
            value: counts[OrderStatus.reshipment] ?? 0,
            color: AppColors.statusReshipment,
          ),
          _SignalData(
            label: 'Teslim bekleyen',
            value:
                (counts[OrderStatus.shipped] ?? 0) +
                (counts[OrderStatus.reshipment] ?? 0),
            color: AppColors.primary,
          ),
        ];
      case OrdersListMode.cancelled:
        return [
          _SignalData(
            label: 'İptal adedi',
            value: counts[OrderStatus.cancelled] ?? 0,
            color: AppColors.statusCancelled,
          ),
          _SignalData(
            label: 'Toplam tutar',
            value: _sumTotal(visibleOrders).round(),
            color: const Color(0xFFEA580C),
            prefix: '₺',
          ),
          _SignalData(
            label: 'Bugün',
            value: _todayCount(visibleOrders),
            color: const Color(0xFFF97316),
          ),
        ];
      case OrdersListMode.returns:
        return [
          _SignalData(
            label: 'İade adedi',
            value: counts[OrderStatus.returned] ?? 0,
            color: AppColors.statusReshipment,
          ),
          _SignalData(
            label: 'İade tutarı',
            value: _sumTotal(visibleOrders).round(),
            color: const Color(0xFF7C3AED),
            prefix: '₺',
          ),
          _SignalData(
            label: 'Askıda risk',
            value: counts[OrderStatus.onHold] ?? 0,
            color: AppColors.statusOnHold,
          ),
        ];
      case OrdersListMode.all:
        return [
          _SignalData(
            label: 'Yeni',
            value: counts[OrderStatus.newOrder] ?? 0,
            color: AppColors.statusNew,
          ),
          _SignalData(
            label: 'Hazırlanan',
            value: counts[OrderStatus.preparing] ?? 0,
            color: AppColors.statusPreparing,
          ),
          _SignalData(
            label: 'Kargoda',
            value: counts[OrderStatus.shipped] ?? 0,
            color: AppColors.statusShipping,
          ),
          _SignalData(
            label: 'Teslim',
            value: counts[OrderStatus.delivered] ?? 0,
            color: AppColors.statusDelivered,
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = _modeConfig();
    final state = ref.watch(ordersControllerProvider);
    final visibleOrders = _filterOrders(state.orders);
    final signals = _buildSignals(visibleOrders);
    final heroStats = _buildHeroStats(visibleOrders);

    if (state.isLoading && state.orders.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        body: const SafeArea(child: _OrdersListLoadingScreen()),
      );
    }

    if (state.errorMessage != null && state.orders.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        body: SafeArea(
          child: _OrdersListErrorState(
            title: 'Sipariş akışı alınamadı',
            message: state.errorMessage!,
            onRetry: _loadOrders,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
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
            Positioned(
              top: -120,
              right: -90,
              child: _BackgroundOrb(
                size: 260,
                colors: [
                  config.accent.withValues(alpha: 0.18),
                  config.accent.withValues(alpha: 0),
                ],
              ),
            ),
            const Positioned(
              top: 180,
              left: -100,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x2214B8A6), Color(0x0014B8A6)],
              ),
            ),
            RefreshIndicator(
              color: config.accent,
              onRefresh: _loadOrders,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverSafeArea(
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed([
                          _OrdersTopBar(
                            title: config.title,
                            accent: config.accent,
                            isRefreshing:
                                state.isLoading && state.orders.isNotEmpty,
                            onRefresh: _loadOrders,
                          ),
                          const SizedBox(height: 22),
                          _OrdersHero(
                            config: config,
                            stats: heroStats,
                            visibleCount: visibleOrders.length,
                            hasFilter:
                                _searchQuery.isNotEmpty ||
                                _selectedStatus != null,
                          ),
                          if (state.errorMessage != null &&
                              state.orders.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _InlineIssueBanner(
                              message:
                                  'Son yenilemede sorun oluştu. Elde kalan son sipariş verisi gösteriliyor.',
                              onRetry: _loadOrders,
                            ),
                          ],
                          const SizedBox(height: 20),
                          _SignalStrip(signals: signals),
                          const SizedBox(height: 22),
                          _SearchControlCard(
                            searchController: _searchController,
                            searchQuery: _searchQuery,
                            showAllDates: _showAllDates,
                            visibleCount: visibleOrders.length,
                            totalCount: state.orders.length,
                            mode: widget.mode,
                            selectedStatus: _selectedStatus,
                            accent: config.accent,
                            onSearchChanged: (value) {
                              setState(() => _searchQuery = value);
                            },
                            onSearchCleared: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            onToggleDateRange: (value) {
                              setState(() => _showAllDates = value);
                            },
                            onStatusChanged: (status) {
                              setState(() => _selectedStatus = status);
                            },
                          ),
                          const SizedBox(height: 22),
                          _SectionBlockHeader(
                            eyebrow: 'CANLI LİSTE',
                            title: config.title,
                            subtitle:
                                'Her kart sipariş numarası, kanal, müşteri, ürün yükü ve tutar bilgisini birlikte gösterir.',
                          ),
                          const SizedBox(height: 14),
                          if (visibleOrders.isEmpty)
                            _OrdersListEmptyState(
                              message: _emptyMessage(config),
                              accent: config.accent,
                            )
                          else
                            ...visibleOrders.map(
                              (order) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _PremiumOrderCard(
                                  order: order,
                                  dateFormat: _dateFormat,
                                  currencyFormat: _currencyFormat,
                                  onTap: () => _openOrder(order),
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

  String _emptyMessage(_ModeConfig config) {
    if (_searchQuery.isNotEmpty || _selectedStatus != null) {
      return AppStrings.t('Arama veya filtreye uygun sipariş bulunamadı.');
    }
    return config.emptyMessage;
  }
}

class _ModeConfig {
  const _ModeConfig({
    required this.title,
    required this.eyebrow,
    required this.subtitle,
    required this.emptyMessage,
    required this.icon,
    required this.startColor,
    required this.endColor,
    required this.accent,
  });

  final String title;
  final String eyebrow;
  final String subtitle;
  final String emptyMessage;
  final IconData icon;
  final Color startColor;
  final Color endColor;
  final Color accent;
}

class _HeroStatData {
  const _HeroStatData({required this.label, required this.value});

  final String label;
  final String value;
}

class _SignalData {
  const _SignalData({
    required this.label,
    required this.value,
    required this.color,
    this.prefix = '',
  });

  final String label;
  final int value;
  final Color color;
  final String prefix;
}

class _OrdersTopBar extends StatelessWidget {
  const _OrdersTopBar({
    required this.title,
    required this.accent,
    required this.isRefreshing,
    required this.onRefresh,
  });

  final String title;
  final Color accent;
  final bool isRefreshing;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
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
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: AppColors.textPrimary,
            tooltip: AppStrings.t('Geri'),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            AppStrings.t(title),
            style: AppTextStyles.heading2.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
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
            onPressed: isRefreshing ? null : () => onRefresh(),
            icon: isRefreshing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: accent,
                    ),
                  )
                : const Icon(Icons.refresh_rounded),
            color: AppColors.textPrimary,
            tooltip: AppStrings.t('Yenile'),
          ),
        ),
      ],
    );
  }
}

class _OrdersHero extends StatelessWidget {
  const _OrdersHero({
    required this.config,
    required this.stats,
    required this.visibleCount,
    required this.hasFilter,
  });

  final _ModeConfig config;
  final List<_HeroStatData> stats;
  final int visibleCount;
  final bool hasFilter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [config.startColor, config.endColor],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: config.accent.withValues(alpha: 0.26),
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
                    Colors.white.withValues(alpha: 0.24),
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
                  AppStrings.t(config.eyebrow),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(config.icon, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.t(config.title),
                          style: AppTextStyles.heading2.copyWith(
                            color: Colors.white,
                            fontSize: 26,
                            height: 1.08,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppStrings.t(config.subtitle),
                          style: AppTextStyles.body.copyWith(
                            color: Colors.white.withValues(alpha: 0.8),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  for (var i = 0; i < stats.length; i++) ...[
                    Expanded(child: _HeroStatCard(data: stats[i])),
                    if (i != stats.length - 1) const SizedBox(width: 10),
                  ],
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
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      AppStrings.t('$visibleCount sipariş görünür durumda'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      AppStrings.t(
                        hasFilter ? 'Filtre aktif' : 'Canlı görünüm',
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

class _HeroStatCard extends StatelessWidget {
  const _HeroStatCard({required this.data});

  final _HeroStatData data;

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
            AppStrings.t(data.label),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
  const _SignalStrip({required this.signals});

  final List<_SignalData> signals;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: signals
          .map(
            (signal) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: signal.color.withValues(alpha: 0.14)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: signal.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppStrings.t(signal.label),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppStrings.t('${signal.prefix}${signal.value}'),
                    style: AppTextStyles.subtitle.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _SearchControlCard extends StatelessWidget {
  const _SearchControlCard({
    required this.searchController,
    required this.searchQuery,
    required this.showAllDates,
    required this.visibleCount,
    required this.totalCount,
    required this.mode,
    required this.selectedStatus,
    required this.accent,
    required this.onSearchChanged,
    required this.onSearchCleared,
    required this.onToggleDateRange,
    required this.onStatusChanged,
  });

  final TextEditingController searchController;
  final String searchQuery;
  final bool showAllDates;
  final int visibleCount;
  final int totalCount;
  final OrdersListMode mode;
  final OrderStatus? selectedStatus;
  final Color accent;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchCleared;
  final ValueChanged<bool> onToggleDateRange;
  final ValueChanged<OrderStatus?> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final statusOptions = [
      (null, 'Tümü', accent),
      (OrderStatus.newOrder, 'Yeni', AppColors.statusNew),
      (OrderStatus.preparing, 'Hazırlanan', AppColors.statusPreparing),
      (OrderStatus.shipped, 'Kargoda', AppColors.statusShipping),
      (OrderStatus.delivered, 'Teslim', AppColors.statusDelivered),
      (OrderStatus.reshipment, 'Yeniden gönderim', AppColors.statusReshipment),
      (OrderStatus.onHold, 'Askıda', AppColors.statusOnHold),
      (OrderStatus.cancelled, 'İptal', AppColors.statusCancelled),
      (OrderStatus.returned, 'İade', const Color(0xFFDC2626)),
    ];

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.t('Arama ve görünüm kontrolü'),
                  style: AppTextStyles.subtitle.copyWith(fontSize: 18),
                ),
              ),
              Text(
                AppStrings.t('$visibleCount / $totalCount kayıt'),
                style: AppTextStyles.caption.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: AppStrings.t(
                'Sipariş no, müşteri, kanal veya ürün adı ara',
              ),
              prefixIcon: Icon(Icons.search_rounded, color: accent),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: onSearchCleared,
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
                borderSide: BorderSide(color: accent, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.textSecondary.withValues(alpha: 0.8),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.t(
                          'Varsayılan görünüm son 6 aya odaklanır. Sipariş numarasıyla arama yaptığında daha eski kayıtlar da listelenebilir.',
                        ),
                        style: AppTextStyles.caption.copyWith(height: 1.45),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  value: showAllDates,
                  onChanged: onToggleDateRange,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  activeThumbColor: accent,
                  activeTrackColor: accent.withValues(alpha: 0.35),
                  title: Text(
                    AppStrings.t('6 ay sınırını kaldır'),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    AppStrings.t('Daha eski siparişleri de listele'),
                    style: AppTextStyles.small,
                  ),
                ),
              ],
            ),
          ),
          if (mode == OrdersListMode.all) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: statusOptions
                  .map(
                    (option) => _StatusChoiceChip(
                      label: option.$2,
                      color: option.$3,
                      isSelected: selectedStatus == option.$1,
                      onTap: () => onStatusChanged(option.$1),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChoiceChip extends StatelessWidget {
  const _StatusChoiceChip({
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
                      color: color.withValues(alpha: 0.24),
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

class _SectionBlockHeader extends StatelessWidget {
  const _SectionBlockHeader({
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
            color: AppColors.primary,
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

class _PremiumOrderCard extends StatelessWidget {
  const _PremiumOrderCard({
    required this.order,
    required this.dateFormat,
    required this.currencyFormat,
    required this.onTap,
  });

  final Order order;
  final DateFormat dateFormat;
  final NumberFormat currencyFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = OrderStatusX.fromString(order.status);
    final statusColor = _statusColor(status);
    final channelColor = _channelColor(order.channel);
    final itemCount = order.items.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );
    final leadItem = order.items.isEmpty
        ? AppStrings.t('Ürün bilgisi yok')
        : order.items.first.name;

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
                _OrderChannelBadge(
                  channelName: order.channel,
                  channelColor: channelColor,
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
                                  order.orderNo,
                                  style: AppTextStyles.heading3.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  order.customerName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.body.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          _StatusPill(
                            label: status.displayName,
                            icon: _statusIcon(status),
                            color: statusColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MiniPill(label: order.channel, color: channelColor),
                          _MiniPill(
                            label: '$itemCount ürün',
                            color: AppColors.textSecondary,
                          ),
                          _MiniPill(
                            label: dateFormat.format(order.createdAt),
                            color: const Color(0xFF64748B),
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
                                    AppStrings.t('İlk ürün'),
                                    style: AppTextStyles.small.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    leadItem,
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
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  AppStrings.t('Toplam'),
                                  style: AppTextStyles.small.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  currencyFormat.format(order.total),
                                  style: AppTextStyles.subtitle.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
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
                const SizedBox(width: 12),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.16),
                    ),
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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

class _OrderChannelBadge extends StatelessWidget {
  const _OrderChannelBadge({
    required this.channelName,
    required this.channelColor,
  });

  final String channelName;
  final Color channelColor;

  @override
  Widget build(BuildContext context) {
    final icon = _channelIcon(channelName);

    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            channelColor.withValues(alpha: 0.16),
            const Color(0xFFF8FAFC),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: channelColor.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: channelColor.withValues(alpha: 0.1),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: channelColor.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: channelColor, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        AppStrings.t(label),
        style: AppTextStyles.small.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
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

class _OrdersListLoadingScreen extends StatelessWidget {
  const _OrdersListLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        SizedBox(height: 8),
        _LoadingBar(widthFactor: 0.42, height: 18),
        SizedBox(height: 20),
        _LoadingBox(height: 220),
        SizedBox(height: 18),
        _LoadingBox(height: 120),
        SizedBox(height: 18),
        _LoadingBox(height: 148),
        SizedBox(height: 12),
        _LoadingBox(height: 148),
        SizedBox(height: 12),
        _LoadingBox(height: 148),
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

class _OrdersListErrorState extends StatelessWidget {
  const _OrdersListErrorState({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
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
                AppStrings.t(title),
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

class _OrdersListEmptyState extends StatelessWidget {
  const _OrdersListEmptyState({required this.message, required this.accent});

  final String message;
  final Color accent;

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
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(Icons.inbox_rounded, color: accent, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t(message),
            textAlign: TextAlign.center,
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Filtreleri gevşeterek veya tarih sınırını kaldırarak daha geniş sonuç görebilirsin.',
            ),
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

Color _statusColor(OrderStatus status) {
  switch (status) {
    case OrderStatus.newOrder:
      return AppColors.statusNew;
    case OrderStatus.preparing:
      return AppColors.statusPreparing;
    case OrderStatus.shipped:
      return AppColors.statusShipping;
    case OrderStatus.delivered:
      return AppColors.statusDelivered;
    case OrderStatus.reshipment:
      return AppColors.statusReshipment;
    case OrderStatus.onHold:
      return AppColors.statusOnHold;
    case OrderStatus.cancelled:
      return AppColors.statusCancelled;
    case OrderStatus.returned:
      return const Color(0xFFDC2626);
  }
}

IconData _statusIcon(OrderStatus status) {
  switch (status) {
    case OrderStatus.newOrder:
      return Icons.bolt_rounded;
    case OrderStatus.preparing:
      return Icons.inventory_rounded;
    case OrderStatus.shipped:
      return Icons.local_shipping_rounded;
    case OrderStatus.delivered:
      return Icons.check_circle_rounded;
    case OrderStatus.reshipment:
      return Icons.repeat_rounded;
    case OrderStatus.onHold:
      return Icons.pause_circle_filled_rounded;
    case OrderStatus.cancelled:
      return Icons.cancel_rounded;
    case OrderStatus.returned:
      return Icons.assignment_return_rounded;
  }
}

IconData _channelIcon(String channelName) {
  final normalized = channelName.toLowerCase();

  if (normalized.contains('amazon')) return Icons.shopping_bag_rounded;
  if (normalized.contains('trendyol')) return Icons.storefront_rounded;
  if (normalized.contains('hepsiburada')) return Icons.local_mall_rounded;
  if (normalized.contains('n11')) return Icons.sell_rounded;

  return Icons.inventory_2_rounded;
}

Color _channelColor(String channelName) {
  final normalized = channelName.toLowerCase();

  if (normalized.contains('trendyol')) return AppColors.channelTrendyol;
  if (normalized.contains('hepsiburada')) return AppColors.channelHepsiburada;
  if (normalized.contains('amazon')) return AppColors.channelAmazon;
  if (normalized.contains('n11')) return AppColors.channelN11;

  return AppColors.primary;
}
