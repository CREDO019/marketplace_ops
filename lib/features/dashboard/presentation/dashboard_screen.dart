import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/analytics/presentation/analytics_screen.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/billing/presentation/billing_center_screen.dart';
import 'package:marketplace_ops/features/dashboard/application/dashboard_controller.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/dashboard_activity.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/dashboard_summary.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/low_stock_item.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/marketplace_status.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/sales_chart_point.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/top_selling_product.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order_status.dart';
import 'package:marketplace_ops/features/warehouse/presentation/picking_queue_screen.dart';
import 'package:marketplace_ops/features/warehouse/presentation/stock_count_screen.dart';
import 'package:marketplace_ops/features/warehouse/presentation/warehouses_screen.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback onSeeNewOrders;
  final VoidCallback onOpenProducts;
  final VoidCallback onOpenChannels;
  final VoidCallback onOpenSettings;

  const DashboardScreen({
    super.key,
    required this.onSeeNewOrders,
    required this.onOpenProducts,
    required this.onOpenChannels,
    required this.onOpenSettings,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _introOpacity;
  late final Animation<Offset> _introSlide;

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  );
  final NumberFormat _compactCurrencyFormat = NumberFormat.compactCurrency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 1,
  );
  final NumberFormat _compactNumberFormat = NumberFormat.compact(
    locale: 'tr_TR',
  );
  DateFormat get _dayFormat => DateFormat('d MMM', AppStrings.dateLocale);
  DateFormat get _timeFormat => DateFormat('HH:mm', AppStrings.dateLocale);
  DateFormat get _syncFormat => DateFormat('HH:mm', AppStrings.dateLocale);

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: AppDurations.slower,
    );
    _introOpacity = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOutCubic,
    );
    _introSlide = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
        );

    Future.microtask(() {
      ref.read(dashboardControllerProvider.notifier).loadDashboard();
    });
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  int _calculatePendingTasks(DashboardState state) {
    final shipmentTasks = state.summary?.pendingShipments ?? 0;
    final lowStockTasks = state.lowStockItems.length;
    final channelIssueTasks = state.marketplaceStatuses
        .where((status) => (status.pendingIssues ?? 0) > 0)
        .length;

    return shipmentTasks + lowStockTasks + channelIssueTasks;
  }

  int _onlineChannelCount(List<MarketplaceStatus> statuses) {
    return statuses.where((status) => status.isOnline).length;
  }

  int _channelIssueCount(List<MarketplaceStatus> statuses) {
    return statuses.fold<int>(
      0,
      (sum, status) => sum + (status.pendingIssues ?? 0),
    );
  }

  double? _calculateOrderTrendPercent(List<SalesChartPoint> chartPoints) {
    if (chartPoints.length < 2) return null;

    final sortedPoints = [...chartPoints]
      ..sort((a, b) => a.date.compareTo(b.date));

    final currentOrders = sortedPoints.last.orders;
    final previousOrders = sortedPoints[sortedPoints.length - 2].orders;

    if (previousOrders == 0) {
      if (currentOrders == 0) return 0;
      return null;
    }

    return ((currentOrders - previousOrders) / previousOrders) * 100;
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return AppStrings.t('Günaydın');
    if (hour < 18) return AppStrings.t('İyi günler');
    return AppStrings.t('İyi akşamlar');
  }

  String _formatCurrency(double value) {
    if (value.abs() >= 100000) {
      return _compactCurrencyFormat.format(value);
    }
    return _currencyFormat.format(value);
  }

  String _formatCompactInt(int value) => _compactNumberFormat.format(value);

  String _relativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return AppStrings.t('Şimdi');
    if (diff.inMinutes < 60) {
      return AppStrings.t('${diff.inMinutes} dk önce');
    }
    if (diff.inHours < 24) return AppStrings.t('${diff.inHours} sa önce');
    return AppStrings.t('${diff.inDays} gün önce');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardControllerProvider);
    final authState = ref.watch(authControllerProvider);

    if (state.errorMessage != null && state.summary == null) {
      return _DashboardErrorState(
        errorMessage: state.errorMessage!,
        onRetry: () => ref.read(dashboardControllerProvider.notifier).refresh(),
      );
    }

    if (state.summary == null) {
      return const _DashboardLoadingState();
    }

    if (!_introController.isCompleted) {
      _introController.forward();
    }

    final summary = state.summary!;
    final pendingTasks = _calculatePendingTasks(state);
    final trendPercent = _calculateOrderTrendPercent(state.chartPoints);
    final onlineChannels = _onlineChannelCount(state.marketplaceStatuses);
    final issueCount = _channelIssueCount(state.marketplaceStatuses);
    final userName = _capitalize(
      authState.userName?.trim() ?? AppStrings.t('Operasyon ekibi'),
    );
    final isRefreshing = state.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(dashboardControllerProvider.notifier).refresh(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: SlideTransition(
                  position: _introSlide,
                  child: FadeTransition(
                    opacity: _introOpacity,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.lg,
                        AppSpacing.pageHorizontal,
                        AppSpacing.xxxl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DashboardHero(
                            greeting: _greeting(),
                            userName: userName,
                            revenue: _formatCurrency(summary.todaysRevenue),
                            orders: summary.todaysOrders,
                            averageBasket: _formatCurrency(
                              summary.todaysRevenue /
                                  math.max(summary.todaysOrders, 1),
                            ),
                            pendingShipments: summary.pendingShipments,
                            pendingTasks: pendingTasks,
                            activeChannels: onlineChannels,
                            totalChannels: math.max(summary.totalChannels, 0),
                            trendPercent: trendPercent,
                            isRefreshing: isRefreshing,
                            onRefresh: () => ref
                                .read(dashboardControllerProvider.notifier)
                                .refresh(),
                            onOpenOrders: widget.onSeeNewOrders,
                            onOpenSettings: widget.onOpenSettings,
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          _DashboardSection(
                            eyebrow: 'Komuta kartlari',
                            title: 'Gunluk akisi tek ekranda yonet',
                            description:
                                'Siparis, stok, kanal ve e-belge operasyonlarini dogrudan panelden ac.',
                            child: _buildActionGrid(
                              context,
                              authState: authState,
                              summary: summary,
                              lowStockItems: state.lowStockItems,
                              onlineChannels: onlineChannels,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          _DashboardSection(
                            eyebrow: 'Operasyon radari',
                            title: 'Bugunu bozan sinyaller once gorunsun',
                            description:
                                'Panel, tamamlanmasi gereken isleri ve riskleri en yukari alir.',
                            child: _buildSpotlightLane(
                              summary: summary,
                              lowStockItems: state.lowStockItems,
                              issueCount: issueCount,
                              pendingTasks: pendingTasks,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          _DashboardSection(
                            eyebrow: 'Trafigin ritmi',
                            title: 'Siparis ivmesini hizli oku',
                            description:
                                'Son gunlerdeki siparis hacmini bugunun ciro verisiyle birlikte oku.',
                            actionLabel: 'Siparisler',
                            onActionTap: widget.onSeeNewOrders,
                            child: _TrendBoard(
                              points: state.chartPoints,
                              totalRevenue: _formatCurrency(
                                summary.todaysRevenue,
                              ),
                              totalOrders: summary.todaysOrders,
                              dateFormat: _dayFormat,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          _DashboardSection(
                            eyebrow: 'Son siparisler',
                            title: 'Kritik siparisler gorus alaninda kalsin',
                            description:
                                'Son hareketleri ve siparis durumlarini ekrana dagilmadan takip et.',
                            actionLabel: 'Tumunu gor',
                            onActionTap: widget.onSeeNewOrders,
                            child: _buildRecentOrders(state.recentOrders),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          _DashboardSection(
                            eyebrow: 'Stok baskisi',
                            title: 'Dusuk stok riskleri',
                            description:
                                'Esik altina dusen SKUlari ve risk seviyelerini one cikar.',
                            actionLabel: 'Envanter',
                            onActionTap: widget.onOpenProducts,
                            child: _buildLowStockAlerts(state.lowStockItems),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          _DashboardSection(
                            eyebrow: 'Kanal sagligi',
                            title: 'Pazar yeri baglantilarini izle',
                            description:
                                'Bagli kanallarin son senkron zamanini ve acik issue sayisini tek listede topla.',
                            actionLabel: 'Kanallar',
                            onActionTap: widget.onOpenChannels,
                            child: _buildMarketplaceStatus(
                              state.marketplaceStatuses,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          _DashboardSection(
                            eyebrow: 'Aktivite zamani',
                            title: 'Ekip ve sistem hareketleri',
                            description:
                                'Paneldeki kritik aksiyonlari sirali bir zaman akisinda takip et.',
                            child: _buildActivities(state.activities),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          _DashboardSection(
                            eyebrow: 'Ticari ozet',
                            title: 'En cok satan urunler',
                            description:
                                'Hangi SKUlar ciroyu tasiyor, hangi kanal one cikiyor hizli gor.',
                            actionLabel: 'Urunler',
                            onActionTap: widget.onOpenProducts,
                            child: _buildTopSelling(state.topSellingProducts),
                          ),
                          const SizedBox(height: 48),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionGrid(
    BuildContext context, {
    required AuthState authState,
    required DashboardSummary summary,
    required List<LowStockItem> lowStockItems,
    required int onlineChannels,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1100
        ? 4
        : width >= 760
        ? 3
        : 2;
    final actions = <_ActionCardData>[
      _ActionCardData(
        title: 'Siparis akisi',
        subtitle: '${summary.todaysOrders} siparis bugun goruldu',
        icon: Icons.dashboard_customize_rounded,
        accent: const Color(0xFF2563EB),
        value: _formatCompactInt(summary.todaysOrders),
        onTap: widget.onSeeNewOrders,
      ),
      _ActionCardData(
        title: 'Urun kontrolu',
        subtitle: '${lowStockItems.length} stok sinyali acik',
        icon: Icons.inventory_2_rounded,
        accent: const Color(0xFF0F766E),
        value: _formatCompactInt(lowStockItems.length),
        onTap: widget.onOpenProducts,
      ),
      _ActionCardData(
        title: 'Kanal sagligi',
        subtitle: '$onlineChannels/${summary.totalChannels} kanal aktif',
        icon: Icons.storefront_rounded,
        accent: const Color(0xFFF97316),
        value: _formatCompactInt(onlineChannels),
        onTap: widget.onOpenChannels,
      ),
      _ActionCardData(
        title: 'Toplama kuyru',
        subtitle: '${summary.pendingShipments} siparis hazirlaniyor',
        icon: Icons.local_shipping_rounded,
        accent: const Color(0xFF7C3AED),
        value: _formatCompactInt(summary.pendingShipments),
        onTap: () {
          if (!authState.hasPermission(AppPermission.performPicking)) {
            showPermissionDeniedSnackBar(
              context,
              permission: AppPermission.performPicking,
            );
            return;
          }

          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const PickingQueueScreen()));
        },
      ),
      _ActionCardData(
        title: 'Stok sayim',
        subtitle: 'Depo sayim ve denge islemleri',
        icon: Icons.fact_check_rounded,
        accent: const Color(0xFFDC2626),
        value: 'Canli',
        onTap: () {
          if (!authState.hasPermission(AppPermission.performStockCount)) {
            showPermissionDeniedSnackBar(
              context,
              permission: AppPermission.performStockCount,
            );
            return;
          }

          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const StockCountScreen()));
        },
      ),
      _ActionCardData(
        title: 'Depolar',
        subtitle: 'Çoklu depo stoğunu ve transfer baskısını izle',
        icon: Icons.warehouse_rounded,
        accent: const Color(0xFF0F766E),
        value: 'Ağ',
        onTap: () {
          if (!authState.hasPermission(AppPermission.viewWarehouses)) {
            showPermissionDeniedSnackBar(
              context,
              permission: AppPermission.viewWarehouses,
            );
            return;
          }

          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const WarehousesScreen()));
        },
      ),
      _ActionCardData(
        title: 'Fatura merkezi',
        subtitle: 'Bekleyen ve kesilen e-belgeleri ac',
        icon: Icons.receipt_long_rounded,
        accent: const Color(0xFF0891B2),
        value: 'PDF',
        onTap: () {
          if (!authState.hasPermission(AppPermission.viewBilling)) {
            showPermissionDeniedSnackBar(
              context,
              permission: AppPermission.viewBilling,
            );
            return;
          }

          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BillingCenterScreen()),
          );
        },
      ),
      _ActionCardData(
        title: 'Analitik',
        subtitle: 'KPI ve trend katmanini gor',
        icon: Icons.insights_rounded,
        accent: const Color(0xFF10B981),
        value: _formatCurrency(summary.todaysRevenue),
        onTap: () {
          if (!authState.hasPermission(AppPermission.viewAnalytics)) {
            showPermissionDeniedSnackBar(
              context,
              permission: AppPermission.viewAnalytics,
            );
            return;
          }

          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const AnalyticsScreen()));
        },
      ),
      _ActionCardData(
        title: 'Ayarlar',
        subtitle: 'Firma, rol ve güvenlik yüzeyi',
        icon: Icons.tune_rounded,
        accent: const Color(0xFF475569),
        value: 'Panel',
        onTap: widget.onOpenSettings,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: actions.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: width >= 760 ? 1.18 : 1.05,
      ),
      itemBuilder: (context, index) => _ActionCard(data: actions[index]),
    );
  }

  Widget _buildSpotlightLane({
    required DashboardSummary summary,
    required List<LowStockItem> lowStockItems,
    required int issueCount,
    required int pendingTasks,
  }) {
    final cards = [
      _SpotlightData(
        title: 'Sevkiyat basinci',
        metric: '${summary.pendingShipments}',
        description: 'Bugun paketlenmesi gereken siparis sayisi.',
        tone: const Color(0xFF1D4ED8),
        icon: Icons.local_shipping_outlined,
      ),
      _SpotlightData(
        title: 'Stok riski',
        metric: '${lowStockItems.length}',
        description: 'Esik altina inen urunleri hizlica ayikla.',
        tone: const Color(0xFFDC2626),
        icon: Icons.warning_amber_rounded,
      ),
      _SpotlightData(
        title: 'Acil issue',
        metric: '$issueCount',
        description: '$pendingTasks toplam gorev panelde takip ediliyor.',
        tone: const Color(0xFFF97316),
        icon: Icons.radar_rounded,
      ),
    ];

    return SizedBox(
      height: 178,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, index) =>
            SizedBox(width: 262, child: _SpotlightCard(data: cards[index])),
      ),
    );
  }

  Widget _buildRecentOrders(List<Order> recentOrders) {
    if (recentOrders.isEmpty) {
      return const _PanelEmptyState(
        icon: Icons.inbox_outlined,
        message: 'Yeni siparis bulunmuyor.',
      );
    }

    return Column(
      children: recentOrders
          .take(5)
          .map(
            (order) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _RecentOrderCard(
                order: order,
                onTap: widget.onSeeNewOrders,
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildLowStockAlerts(List<LowStockItem> lowStockItems) {
    if (lowStockItems.isEmpty) {
      return const _PanelEmptyState(
        icon: Icons.inventory_2_outlined,
        message: 'Dusuk stokta urun bulunmuyor.',
      );
    }

    return Column(
      children: lowStockItems
          .take(5)
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _LowStockCard(item: item),
            ),
          )
          .toList(),
    );
  }

  Widget _buildMarketplaceStatus(List<MarketplaceStatus> statuses) {
    if (statuses.isEmpty) {
      return const _PanelEmptyState(
        icon: Icons.store_mall_directory_outlined,
        message: 'Pazar yeri baglantisi bulunmuyor.',
      );
    }

    return Column(
      children: statuses
          .map(
            (status) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _MarketplaceHealthCard(
                status: status,
                syncFormat: _syncFormat,
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildActivities(List<DashboardActivity> activities) {
    if (activities.isEmpty) {
      return const _PanelEmptyState(
        icon: Icons.history_toggle_off_rounded,
        message: 'Kaydedilmis aktivite yok.',
      );
    }

    return Column(
      children: activities
          .take(6)
          .map(
            (activity) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: _ActivityTimelineRow(
                activity: activity,
                relativeTime: _relativeTime(activity.createdAt),
                exactTime: _timeFormat.format(activity.createdAt),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildTopSelling(List<TopSellingProduct> topSellingProducts) {
    if (topSellingProducts.isEmpty) {
      return const _PanelEmptyState(
        icon: Icons.auto_graph_outlined,
        message: 'Henuz satis verisi yok.',
      );
    }

    return Column(
      children: topSellingProducts
          .take(5)
          .map(
            (product) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _TopSellingProductCard(
                product: product,
                revenueLabel: _formatCurrency(product.revenue),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.greeting,
    required this.userName,
    required this.revenue,
    required this.orders,
    required this.averageBasket,
    required this.pendingShipments,
    required this.pendingTasks,
    required this.activeChannels,
    required this.totalChannels,
    required this.trendPercent,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onOpenOrders,
    required this.onOpenSettings,
  });

  final String greeting;
  final String userName;
  final String revenue;
  final int orders;
  final String averageBasket;
  final int pendingShipments;
  final int pendingTasks;
  final int activeChannels;
  final int totalChannels;
  final double? trendPercent;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final trendTone = trendPercent == null
        ? const Color(0xFFE2E8F0)
        : trendPercent! >= 0
        ? const Color(0xFF86EFAC)
        : const Color(0xFFFDA4AF);
    final trendIcon = trendPercent == null
        ? Icons.horizontal_rule_rounded
        : trendPercent! >= 0
        ? Icons.north_east_rounded
        : Icons.south_east_rounded;
    final trendLabel = trendPercent == null
        ? 'Veri yetersiz'
        : '${trendPercent! >= 0 ? '+' : ''}${trendPercent!.toStringAsFixed(0)}%';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF0F766E)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.26),
            blurRadius: 42,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -34,
            right: -24,
            child: Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -40,
            left: -10,
            child: Container(
              width: 164,
              height: 164,
              decoration: BoxDecoration(
                color: const Color(0xFFF97316).withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Text(
                        AppStrings.t('OPERASYON PANELI'),
                        style: AppTextStyles.small.copyWith(
                          color: Colors.white,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    _HeroIconButton(
                      icon: isRefreshing
                          ? Icons.autorenew_rounded
                          : Icons.refresh_rounded,
                      onTap: onRefresh,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _HeroIconButton(
                      icon: Icons.settings_outlined,
                      onTap: onOpenSettings,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  AppStrings.t('$greeting, $userName'),
                  style: AppTextStyles.heading1.copyWith(
                    color: Colors.white,
                    fontSize: 30,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.t(
                    'Bugunun siparis, stok, kanal ve belge operasyonlarini tek bakista yonet.',
                  ),
                  style: AppTextStyles.body.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetricCard(
                        label: 'Bugunku ciro',
                        value: revenue,
                        caption: '$orders siparis',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _HeroMetricCard(
                        label: 'Ortalama sepet',
                        value: averageBasket,
                        caption: '$pendingShipments kargolanacak',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _HeroSignalPill(
                      icon: trendIcon,
                      label: 'Siparis ivmesi $trendLabel',
                      tone: trendTone,
                    ),
                    _HeroSignalPill(
                      icon: Icons.task_alt_rounded,
                      label: '$pendingTasks acik gorev',
                      tone: const Color(0xFFFDE68A),
                    ),
                    _HeroSignalPill(
                      icon: Icons.storefront_rounded,
                      label: '$activeChannels/$totalChannels kanal aktif',
                      tone: const Color(0xFF93C5FD),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onOpenOrders,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F172A),
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                        ),
                        icon: const Icon(Icons.dashboard_customize_rounded),
                        label: Text(AppStrings.t('Siparis akisina git')),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenSettings,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(54),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                        ),
                        icon: const Icon(Icons.tune_rounded),
                        label: Text(AppStrings.t('Panel ayarlari')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardSection extends StatelessWidget {
  const _DashboardSection({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.child,
    this.actionLabel,
    this.onActionTap,
  });

  final String eyebrow;
  final String title;
  final String description;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(eyebrow).toUpperCase(),
            style: AppTextStyles.small.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.t(title), style: AppTextStyles.heading2),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.t(description),
                      style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                    ),
                  ],
                ),
              ),
              if (actionLabel != null && onActionTap != null) ...[
                const SizedBox(width: AppSpacing.md),
                TextButton(
                  onPressed: onActionTap,
                  child: Text(AppStrings.t(actionLabel!)),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          child,
        ],
      ),
    );
  }
}

class _HeroIconButton extends StatelessWidget {
  const _HeroIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Ink(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _HeroMetricCard extends StatelessWidget {
  const _HeroMetricCard({
    required this.label,
    required this.value,
    required this.caption,
  });

  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.74),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: AppTextStyles.heading2.copyWith(
              color: Colors.white,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppStrings.t(caption),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.68),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSignalPill extends StatelessWidget {
  const _HeroSignalPill({
    required this.icon,
    required this.label,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tone),
          const SizedBox(width: AppSpacing.sm),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCardData {
  const _ActionCardData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String value;
  final VoidCallback onTap;
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.data});

  final _ActionCardData data;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: data.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(data.icon, color: data.accent),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      AppStrings.t(data.value),
                      style: AppTextStyles.small.copyWith(
                        color: data.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(AppStrings.t(data.title), style: AppTextStyles.subtitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppStrings.t(data.subtitle),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotlightData {
  const _SpotlightData({
    required this.title,
    required this.metric,
    required this.description,
    required this.tone,
    required this.icon,
  });

  final String title;
  final String metric;
  final String description;
  final Color tone;
  final IconData icon;
}

class _SpotlightCard extends StatelessWidget {
  const _SpotlightCard({required this.data});

  final _SpotlightData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: data.tone,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: data.tone.withValues(alpha: 0.28),
            blurRadius: 22,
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(data.icon, color: Colors.white),
              ),
              const Spacer(),
              Text(
                data.metric,
                style: AppTextStyles.heading1.copyWith(
                  color: Colors.white,
                  fontSize: 30,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            AppStrings.t(data.title),
            style: AppTextStyles.heading3.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings.t(data.description),
            style: AppTextStyles.body.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendBoard extends StatelessWidget {
  const _TrendBoard({
    required this.points,
    required this.totalRevenue,
    required this.totalOrders,
    required this.dateFormat,
  });

  final List<SalesChartPoint> points;
  final String totalRevenue;
  final int totalOrders;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _TrendStat(
                  label: 'Bugunku siparis',
                  value: '$totalOrders',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _TrendStat(label: 'Bugunku ciro', value: totalRevenue),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          _TrendChart(points: points, dateFormat: dateFormat),
        ],
      ),
    );
  }
}

class _TrendStat extends StatelessWidget {
  const _TrendStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.t(label), style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.sm),
          Text(value, style: AppTextStyles.heading3),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.points, required this.dateFormat});

  final List<SalesChartPoint> points;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const _PanelEmptyState(
        icon: Icons.show_chart_rounded,
        message: 'Grafik verisi bulunmuyor.',
      );
    }

    final sorted = [...points]..sort((a, b) => a.date.compareTo(b.date));
    final maxOrders = sorted.fold<int>(0, (maxValue, item) {
      return item.orders > maxValue ? item.orders : maxValue;
    });
    final safeMax = math.max(maxOrders, 1);

    return SizedBox(
      height: 240,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: sorted.map((point) {
          final ratio = point.orders / safeMax;
          final isPeak = point.orders == maxOrders && maxOrders > 0;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    AppStrings.t('${point.orders}'),
                    style: AppTextStyles.small.copyWith(
                      color: isPeak
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AnimatedContainer(
                    duration: AppDurations.normal,
                    curve: Curves.easeOutCubic,
                    width: double.infinity,
                    height: 156 * ratio.clamp(0.08, 1.0),
                    decoration: BoxDecoration(
                      gradient: isPeak
                          ? const LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [Color(0xFFF97316), Color(0xFFFB923C)],
                            )
                          : const LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                            ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    dateFormat.format(point.date),
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RecentOrderCard extends StatelessWidget {
  const _RecentOrderCard({required this.order, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = OrderStatusX.fromString(order.status);
    final statusColor = _statusColor(status);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: AppGradients.forChannel(order.channel),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Center(
                  child: Text(
                    order.channel.isEmpty
                        ? 'MP'
                        : order.channel
                              .substring(0, math.min(2, order.channel.length))
                              .toUpperCase(),
                    style: AppTextStyles.body.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.orderNo,
                            style: AppTextStyles.subtitle,
                          ),
                        ),
                        _StatusBadge(
                          label: status.displayName,
                          color: statusColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(order.customerName, style: AppTextStyles.body),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      AppStrings.t(
                        '${order.items.length} urun · ${order.channel}',
                      ),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                AppStrings.t('₺${order.total.toStringAsFixed(2)}'),
                style: AppTextStyles.subtitle.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard({required this.item});

  final LowStockItem item;

  @override
  Widget build(BuildContext context) {
    final ratio = item.threshold <= 0
        ? 0.0
        : (item.available / item.threshold).clamp(0.0, 1.0);
    final tone = item.isCritical
        ? const Color(0xFFDC2626)
        : const Color(0xFFF97316);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tone.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.warning_amber_rounded, color: tone),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: AppTextStyles.subtitle),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      AppStrings.t('SKU ${item.sku}'),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              _StatusBadge(
                label: item.isCritical ? 'Kritik' : 'Izleme',
                color: tone,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 10,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(tone),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _DetailStat(
                  label: 'Kalan',
                  value: '${item.available} adet',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _DetailStat(
                  label: 'Esik',
                  value: '${item.threshold} adet',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MarketplaceHealthCard extends StatelessWidget {
  const _MarketplaceHealthCard({
    required this.status,
    required this.syncFormat,
  });

  final MarketplaceStatus status;
  final DateFormat syncFormat;

  @override
  Widget build(BuildContext context) {
    final brandColor = _brandColor(status.name);
    final statusColor = status.isOnline
        ? const Color(0xFF10B981)
        : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: brandColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.storefront_rounded, color: brandColor),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(status.name, style: AppTextStyles.subtitle),
                    ),
                    _StatusBadge(
                      label: status.isOnline ? 'Bagli' : 'Sorunlu',
                      color: statusColor,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.t(
                    '${status.pendingIssues ?? 0} acik issue · ${status.status}',
                  ),
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  status.lastSync == null
                      ? 'Son senkron bilgisi yok'
                      : 'Son senkron ${syncFormat.format(status.lastSync!.toLocal())}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTimelineRow extends StatelessWidget {
  const _ActivityTimelineRow({
    required this.activity,
    required this.relativeTime,
    required this.exactTime,
  });

  final DashboardActivity activity;
  final String relativeTime;
  final String exactTime;

  @override
  Widget build(BuildContext context) {
    final tone = _activityTone(activity.type);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_activityIcon(activity.type), color: tone),
            ),
            Container(
              width: 2,
              height: 44,
              margin: const EdgeInsets.only(top: AppSpacing.sm),
              color: AppColors.border,
            ),
          ],
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        activity.title,
                        style: AppTextStyles.subtitle,
                      ),
                    ),
                    Text(relativeTime, style: AppTextStyles.caption),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  activity.description.isEmpty
                      ? 'Detay bilgisi yok.'
                      : activity.description,
                  style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(exactTime, style: AppTextStyles.small),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopSellingProductCard extends StatelessWidget {
  const _TopSellingProductCard({
    required this.product,
    required this.revenueLabel,
  });

  final TopSellingProduct product;
  final String revenueLabel;

  @override
  Widget build(BuildContext context) {
    final initials = product.sku.isEmpty
        ? 'PR'
        : product.sku
              .substring(0, math.min(2, product.sku.length))
              .toUpperCase();
    final brandGradient = AppGradients.forChannel(product.channel ?? '');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: brandGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                initials,
                style: AppTextStyles.body.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name, style: AppTextStyles.subtitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.t(
                    '${product.unitsSold} adet satildi${product.channel == null || product.channel!.isEmpty ? '' : ' · ${product.channel}'}',
                  ),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(revenueLabel, style: AppTextStyles.subtitle),
              const SizedBox(height: AppSpacing.xs),
              Text(AppStrings.t('Ciro'), style: AppTextStyles.small),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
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

class _DetailStat extends StatelessWidget {
  const _DetailStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.t(label), style: AppTextStyles.small),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: AppTextStyles.subtitle),
        ],
      ),
    );
  }
}

class _PanelEmptyState extends StatelessWidget {
  const _PanelEmptyState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xxxl,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 34, color: AppColors.textSecondary),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppStrings.t(message),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary,
          ),
        ],
      ),
    );
  }
}

class _DashboardLoadingState extends StatelessWidget {
  const _DashboardLoadingState();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFF0F766E)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                AppStrings.t('Panel hazirlaniyor'),
                style: AppTextStyles.heading3,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                AppStrings.t(
                  'Operasyon verileri yuklenirken panel bloklari olusturuluyor.',
                ),
                style: AppTextStyles.bodySecondary,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardErrorState extends StatelessWidget {
  const _DashboardErrorState({
    required this.errorMessage,
    required this.onRetry,
  });

  final String errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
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
                      color: AppColors.statusCancelled.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.wifi_off_rounded,
                      color: AppColors.statusCancelled,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    AppStrings.t('Panel yuklenemedi'),
                    style: AppTextStyles.heading3,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    errorMessage,
                    style: AppTextStyles.bodySecondary,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(AppStrings.t('Tekrar dene')),
                  ),
                ],
              ),
            ),
          ),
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
    case OrderStatus.returned:
      return AppColors.statusCancelled;
  }
}

Color _brandColor(String channelName) {
  switch (channelName.toLowerCase()) {
    case 'trendyol':
      return AppColors.channelTrendyol;
    case 'hepsiburada':
      return AppColors.channelHepsiburada;
    case 'amazon':
      return AppColors.channelAmazon;
    case 'n11':
      return AppColors.channelN11;
    default:
      return AppColors.primary;
  }
}

Color _activityTone(String type) {
  final normalized = type.toLowerCase();
  if (normalized.contains('order') || normalized.contains('siparis')) {
    return AppColors.primary;
  }
  if (normalized.contains('stock') || normalized.contains('stok')) {
    return AppColors.statusOnHold;
  }
  if (normalized.contains('shipment') || normalized.contains('cargo')) {
    return AppColors.secondary;
  }
  if (normalized.contains('invoice') || normalized.contains('fatura')) {
    return const Color(0xFF0891B2);
  }
  return const Color(0xFF475569);
}

IconData _activityIcon(String type) {
  final normalized = type.toLowerCase();
  if (normalized.contains('order') || normalized.contains('siparis')) {
    return Icons.shopping_bag_outlined;
  }
  if (normalized.contains('stock') || normalized.contains('stok')) {
    return Icons.inventory_2_outlined;
  }
  if (normalized.contains('shipment') || normalized.contains('cargo')) {
    return Icons.local_shipping_outlined;
  }
  if (normalized.contains('invoice') || normalized.contains('fatura')) {
    return Icons.receipt_long_outlined;
  }
  return Icons.bolt_outlined;
}
