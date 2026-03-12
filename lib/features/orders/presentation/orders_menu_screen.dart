import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/orders/application/orders_controller.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order_stats.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order_status.dart';
import 'package:marketplace_ops/features/orders/presentation/order_detail_screen.dart';
import 'package:marketplace_ops/features/orders/presentation/orders_list_screen.dart';

class OrdersMenuScreen extends ConsumerStatefulWidget {
  const OrdersMenuScreen({super.key});

  @override
  ConsumerState<OrdersMenuScreen> createState() => _OrdersMenuScreenState();
}

class _OrdersMenuScreenState extends ConsumerState<OrdersMenuScreen> {
  final _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  );
  DateFormat get _dateFormat => DateFormat('dd MMM, HH:mm', AppStrings.dateLocale);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(ordersControllerProvider);
      if (state.orders.isEmpty && !state.isLoading) {
        ref.read(ordersControllerProvider.notifier).loadOrders();
      }
    });
  }

  Future<void> _refresh() {
    return ref.read(ordersControllerProvider.notifier).refresh();
  }

  Future<void> _openMode(BuildContext context, OrdersListMode mode) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => OrdersListScreen(mode: mode)));
    if (!mounted) return;
    await _refresh();
  }

  Future<void> _openOrder(BuildContext context, Order order) async {
    final shouldRefresh = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
    );
    if (!mounted) return;
    if (shouldRefresh == true) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ordersControllerProvider);
    final sortedOrders = [...state.orders]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final stats = state.stats ?? OrderStats.fromOrderList(sortedOrders);
    final statusCounts = _countByStatus(sortedOrders);
    final channelInsights = _buildChannelInsights(sortedOrders);
    final recentOrders = sortedOrders.take(3).toList();

    final actionCards = [
      _ActionCardData(
        title: 'Tüm siparişler',
        description: 'Yeni, hazırlanan ve tamamlanan tüm akışı tek ekranda aç.',
        emphasis: '${stats.total} kayıt',
        hint: 'Genel liste ve detay akışı',
        icon: Icons.inventory_2_rounded,
        startColor: const Color(0xFF0F172A),
        endColor: const Color(0xFF1D4ED8),
        accent: AppColors.primary,
        mode: OrdersListMode.all,
      ),
      _ActionCardData(
        title: 'Kargo aşamasındakiler',
        description:
            'Taşıma ve yeniden gönderim sürecindeki siparişleri yönet.',
        emphasis: '${_shippingCount(statusCounts)} sipariş',
        hint: '${statusCounts[OrderStatus.reshipment] ?? 0} yeniden gönderim',
        icon: Icons.local_shipping_rounded,
        startColor: const Color(0xFF0F766E),
        endColor: const Color(0xFF1D4ED8),
        accent: AppColors.statusShipping,
        mode: OrdersListMode.shipping,
      ),
      _ActionCardData(
        title: 'İptal edilenler',
        description: 'Gelir kaybı ve iptal nedenleri için hızlı takip alanı.',
        emphasis: '${statusCounts[OrderStatus.cancelled] ?? 0} sipariş',
        hint: 'İptal sonrası aksiyon takibi',
        icon: Icons.cancel_rounded,
        startColor: const Color(0xFFB91C1C),
        endColor: const Color(0xFFEA580C),
        accent: AppColors.statusCancelled,
        mode: OrdersListMode.cancelled,
      ),
      _ActionCardData(
        title: 'İade işlemleri',
        description: 'İade talebi, kabul ve ters lojistik sürecini topla.',
        emphasis: '${statusCounts[OrderStatus.returned] ?? 0} kayıt',
        hint:
            '${statusCounts[OrderStatus.onHold] ?? 0} askıda vaka ile birlikte izle',
        icon: Icons.assignment_return_rounded,
        startColor: const Color(0xFF6D28D9),
        endColor: const Color(0xFF9333EA),
        accent: AppColors.statusReshipment,
        mode: OrdersListMode.returns,
      ),
    ];

    final signalCards = [
      _SignalCardData(
        label: 'Yeni sipariş',
        value: statusCounts[OrderStatus.newOrder] ?? 0,
        tone: AppColors.statusNew,
        icon: Icons.bolt_rounded,
        helper: 'İlk işleme alınacak akış',
      ),
      _SignalCardData(
        label: 'Hazırlanan',
        value: statusCounts[OrderStatus.preparing] ?? 0,
        tone: AppColors.statusPreparing,
        icon: Icons.inventory_rounded,
        helper: 'Paketleme ve etiket aşaması',
      ),
      _SignalCardData(
        label: 'Askıda',
        value: statusCounts[OrderStatus.onHold] ?? 0,
        tone: AppColors.statusOnHold,
        icon: Icons.pause_circle_filled_rounded,
        helper: 'Müdahale bekleyen sipariş',
      ),
    ];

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
            const Positioned(
              top: -120,
              right: -80,
              child: _BackgroundOrb(
                size: 260,
                colors: [Color(0x552563EB), Color(0x002563EB)],
              ),
            ),
            const Positioned(
              top: 160,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x4414B8A6), Color(0x0014B8A6)],
              ),
            ),
            const Positioned(
              bottom: 120,
              right: -110,
              child: _BackgroundOrb(
                size: 240,
                colors: [Color(0x338B5CF6), Color(0x008B5CF6)],
              ),
            ),
            RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverSafeArea(
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed([
                          _TopBar(
                            subtitle:
                                'Sipariş akışını, riskleri ve hızla açman gereken alanları tek ekranda topla.',
                            onRefresh: _refresh,
                            isRefreshing:
                                state.isLoading && sortedOrders.isNotEmpty,
                          ),
                          const SizedBox(height: 24),
                          _HeroPanel(
                            totalOrders: stats.total,
                            pendingOrders: stats.pending,
                            todayRevenue: stats.todayRevenue,
                            todayOrderCount: _todayCount(sortedOrders),
                            criticalCount:
                                (statusCounts[OrderStatus.onHold] ?? 0) +
                                (statusCounts[OrderStatus.returned] ?? 0) +
                                (statusCounts[OrderStatus.cancelled] ?? 0),
                            onTapAll: () =>
                                _openMode(context, OrdersListMode.all),
                            formatCurrency: _currencyFormat,
                          ),
                          if (state.errorMessage != null &&
                              sortedOrders.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            _InlineErrorBanner(
                              message:
                                  'Veri yenilenirken sorun oluştu. Son başarılı sipariş listesi gösteriliyor.',
                              onRetry: _refresh,
                            ),
                          ],
                          const SizedBox(height: 28),
                          _SectionHeader(
                            eyebrow: 'Akış alanları',
                            title: 'Operasyon merkezleri',
                            subtitle:
                                'Duruma göre ayrılmış alanlara gir ve ekibin hangi blokta çalışacağını hızla netleştir.',
                          ),
                          const SizedBox(height: 14),
                          ...actionCards.map(
                            (card) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _ActionCard(
                                data: card,
                                onTap: () => _openMode(context, card.mode),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _SectionHeader(
                            eyebrow: 'Canlı sinyal',
                            title: 'Öncelikli operasyon baskısı',
                            subtitle:
                                'Ekibin ilk bakması gereken sipariş kümeleri burada öne çıkar.',
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              for (var i = 0; i < signalCards.length; i++) ...[
                                Expanded(
                                  child: _SignalCard(data: signalCards[i]),
                                ),
                                if (i != signalCards.length - 1)
                                  const SizedBox(width: 12),
                              ],
                            ],
                          ),
                          const SizedBox(height: 26),
                          _PriorityStrip(
                            shippingCount: _shippingCount(statusCounts),
                            onHoldCount: statusCounts[OrderStatus.onHold] ?? 0,
                            returnedCount:
                                statusCounts[OrderStatus.returned] ?? 0,
                            newCount: statusCounts[OrderStatus.newOrder] ?? 0,
                            onTapPrimary: () =>
                                _openMode(context, OrdersListMode.shipping),
                            onTapSecondary: () =>
                                _openMode(context, OrdersListMode.returns),
                          ),
                          const SizedBox(height: 28),
                          _SectionHeader(
                            eyebrow: 'Son hareket',
                            title: 'Yakın zamanda işlenen siparişler',
                            subtitle:
                                'Hızlı kontrol için en son açılan siparişleri burada tutuyoruz.',
                          ),
                          const SizedBox(height: 14),
                          if (state.isLoading && sortedOrders.isEmpty)
                            const _OrdersMenuLoadingState()
                          else if (state.errorMessage != null &&
                              sortedOrders.isEmpty)
                            _OrdersMenuErrorState(onRetry: _refresh)
                          else if (recentOrders.isEmpty)
                            const _OrdersMenuEmptyState()
                          else
                            ...recentOrders.map(
                              (order) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _RecentOrderCard(
                                  order: order,
                                  dateFormat: _dateFormat,
                                  currencyFormat: _currencyFormat,
                                  onTap: () => _openOrder(context, order),
                                ),
                              ),
                            ),
                          if (channelInsights.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            _SectionHeader(
                              eyebrow: 'Kanal dengesi',
                              title: 'Siparişlerin dağıldığı alanlar',
                              subtitle:
                                  'Hangi kanalın daha yoğun sipariş ürettiğini tek bakışta izle.',
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 118,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                itemBuilder: (context, index) {
                                  return _ChannelCard(
                                    insight: channelInsights[index],
                                    currencyFormat: _currencyFormat,
                                  );
                                },
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemCount: channelInsights.length,
                              ),
                            ),
                          ],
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

  int _todayCount(List<Order> orders) {
    final now = DateTime.now();
    return orders.where((order) {
      final createdAt = order.createdAt;
      return createdAt.year == now.year &&
          createdAt.month == now.month &&
          createdAt.day == now.day;
    }).length;
  }

  int _shippingCount(Map<OrderStatus, int> counts) {
    return (counts[OrderStatus.shipped] ?? 0) +
        (counts[OrderStatus.reshipment] ?? 0);
  }

  Map<OrderStatus, int> _countByStatus(List<Order> orders) {
    final counts = {for (final status in OrderStatus.values) status: 0};

    for (final order in orders) {
      final status = OrderStatusX.fromString(order.status);
      counts[status] = (counts[status] ?? 0) + 1;
    }

    return counts;
  }

  List<_ChannelInsight> _buildChannelInsights(List<Order> orders) {
    final map = <String, _ChannelInsight>{};

    for (final order in orders) {
      final key = order.channel.trim().isEmpty ? 'Diğer' : order.channel.trim();
      final previous = map[key];

      map[key] = _ChannelInsight(
        channelName: key,
        orderCount: (previous?.orderCount ?? 0) + 1,
        revenue: (previous?.revenue ?? 0) + order.total,
      );
    }

    final items = map.values.toList()
      ..sort((a, b) => b.orderCount.compareTo(a.orderCount));
    return items.take(4).toList();
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.subtitle,
    required this.onRefresh,
    required this.isRefreshing,
  });

  final String subtitle;
  final Future<void> Function() onRefresh;
  final bool isRefreshing;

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
                AppStrings.t('Sipariş Merkezi'),
                style: AppTextStyles.heading1.copyWith(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.t(subtitle),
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
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: IconButton(
            onPressed: isRefreshing ? null : () => onRefresh(),
            icon: isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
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

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({
    required this.totalOrders,
    required this.pendingOrders,
    required this.todayRevenue,
    required this.todayOrderCount,
    required this.criticalCount,
    required this.onTapAll,
    required this.formatCurrency,
  });

  final int totalOrders;
  final int pendingOrders;
  final double todayRevenue;
  final int todayOrderCount;
  final int criticalCount;
  final VoidCallback onTapAll;
  final NumberFormat formatCurrency;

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
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.28),
            blurRadius: 32,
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
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.28),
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
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Text(
                  AppStrings.t('CANLI OPERASYON'),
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
                AppStrings.t('Bugünkü sipariş akışı tek bakışta netleşsin.'),
                style: AppTextStyles.heading2.copyWith(
                  color: Colors.white,
                  fontSize: 26,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                AppStrings.t(
                  'Genel sipariş hacmi, bekleyen iş yükü ve kritik müdahale alanlarını üst blokta topla.',
                ),
                style: AppTextStyles.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _HeroMetric(
                      label: 'Toplam sipariş',
                      value: totalOrders.toString(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Bekleyen iş',
                      value: pendingOrders.toString(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Bugün ciro',
                      value: formatCurrency.format(todayRevenue),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _DetailMetric(
                        label: 'Bugün açılan',
                        value: '$todayOrderCount sipariş',
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 34,
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                    Expanded(
                      child: _DetailMetric(
                        label: 'Kritik müdahale',
                        value: '$criticalCount vaka',
                      ),
                    ),
                    const SizedBox(width: 14),
                    FilledButton(
                      onPressed: onTapAll,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.textPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(AppStrings.t('Tüm akışı aç')),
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
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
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
          const SizedBox(height: 8),
          Text(
            value,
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

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.68),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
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
          AppStrings.t(eyebrow).toUpperCase(),
          style: AppTextStyles.small.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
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
          style: AppTextStyles.bodySecondary.copyWith(
            height: 1.5,
            color: AppColors.textSecondary.withValues(alpha: 0.88),
          ),
        ),
      ],
    );
  }
}

class _ActionCardData {
  const _ActionCardData({
    required this.title,
    required this.description,
    required this.emphasis,
    required this.hint,
    required this.icon,
    required this.startColor,
    required this.endColor,
    required this.accent,
    required this.mode,
  });

  final String title;
  final String description;
  final String emphasis;
  final String hint;
  final IconData icon;
  final Color startColor;
  final Color endColor;
  final Color accent;
  final OrdersListMode mode;
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.data, required this.onTap});

  final _ActionCardData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: data.accent.withValues(alpha: 0.12)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [data.startColor, data.endColor],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: data.accent.withValues(alpha: 0.22),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(data.icon, color: Colors.white, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t(data.title),
                        style: AppTextStyles.heading3.copyWith(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppStrings.t(data.description),
                        style: AppTextStyles.bodySecondary.copyWith(
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _DataChip(
                            label: data.emphasis,
                            tone: data.accent,
                            isFilled: true,
                          ),
                          _DataChip(
                            label: data.hint,
                            tone: const Color(0xFFCBD5E1),
                            textColor: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: data.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: data.accent,
                    size: 18,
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

class _DataChip extends StatelessWidget {
  const _DataChip({
    required this.label,
    required this.tone,
    this.isFilled = false,
    this.textColor,
  });

  final String label;
  final Color tone;
  final bool isFilled;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isFilled ? tone.withValues(alpha: 0.12) : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isFilled ? tone.withValues(alpha: 0.22) : tone,
        ),
      ),
      child: Text(
        AppStrings.t(label),
        style: AppTextStyles.caption.copyWith(
          color: textColor ?? tone,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SignalCardData {
  const _SignalCardData({
    required this.label,
    required this.value,
    required this.tone,
    required this.icon,
    required this.helper,
  });

  final String label;
  final int value;
  final Color tone;
  final IconData icon;
  final String helper;
}

class _SignalCard extends StatelessWidget {
  const _SignalCard({required this.data});

  final _SignalCardData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: data.tone.withValues(alpha: 0.16)),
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
              color: data.tone.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(data.icon, color: data.tone),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t('${data.value}'),
            style: AppTextStyles.heading2.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.t(data.label),
            style: AppTextStyles.subtitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(data.helper),
            style: AppTextStyles.caption.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _PriorityStrip extends StatelessWidget {
  const _PriorityStrip({
    required this.shippingCount,
    required this.onHoldCount,
    required this.returnedCount,
    required this.newCount,
    required this.onTapPrimary,
    required this.onTapSecondary,
  });

  final int shippingCount;
  final int onHoldCount;
  final int returnedCount;
  final int newCount;
  final VoidCallback onTapPrimary;
  final VoidCallback onTapSecondary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.2),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.radar_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppStrings.t('Müdahale radarında öne çıkan kümeler'),
                  style: AppTextStyles.subtitle.copyWith(
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t(
              'Sevkiyat baskısı, askıda kalan işler ve yeni sipariş temposu aynı blokta görünür olsun.',
            ),
            style: AppTextStyles.body.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _DarkStatChip(label: 'Sevkiyat', value: '$shippingCount'),
              _DarkStatChip(label: 'Askıda', value: '$onHoldCount'),
              _DarkStatChip(label: 'İade', value: '$returnedCount'),
              _DarkStatChip(label: 'Yeni', value: '$newCount'),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onTapPrimary,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(AppStrings.t('Kargo akışını aç')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: onTapSecondary,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(AppStrings.t('İade alanını aç')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DarkStatChip extends StatelessWidget {
  const _DarkStatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label ',
              style: AppTextStyles.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentOrderCard extends StatelessWidget {
  const _RecentOrderCard({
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: channelColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    order.channel.isNotEmpty
                        ? order.channel[0].toUpperCase()
                        : 'M',
                    style: TextStyle(
                      color: channelColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t(
                          '${order.orderNo} · ${order.customerName}',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.subtitle.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        order.channel,
                        style: AppTextStyles.caption.copyWith(
                          color: channelColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        dateFormat.format(order.createdAt),
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      currencyFormat.format(order.total),
                      style: AppTextStyles.subtitle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _StatusBadge(label: status.displayName, color: statusColor),
                  ],
                ),
              ],
            ),
          ),
        ),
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

class _ChannelInsight {
  const _ChannelInsight({
    required this.channelName,
    required this.orderCount,
    required this.revenue,
  });

  final String channelName;
  final int orderCount;
  final double revenue;
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.insight, required this.currencyFormat});

  final _ChannelInsight insight;
  final NumberFormat currencyFormat;

  @override
  Widget build(BuildContext context) {
    final tone = _channelColor(insight.channelName);

    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tone.withValues(alpha: 0.14)),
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              insight.channelName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: tone,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Spacer(),
          Text(
            AppStrings.t('${insight.orderCount} sipariş'),
            style: AppTextStyles.heading3.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            currencyFormat.format(insight.revenue),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message, required this.onRetry});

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

class _OrdersMenuLoadingState extends StatelessWidget {
  const _OrdersMenuLoadingState();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _LoadingTile(),
        SizedBox(height: 12),
        _LoadingTile(),
        SizedBox(height: 12),
        _LoadingTile(),
      ],
    );
  }
}

class _LoadingTile extends StatelessWidget {
  const _LoadingTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 92,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: 160,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 12,
                    width: 100,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(999),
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

class _OrdersMenuErrorState extends StatelessWidget {
  const _OrdersMenuErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.statusCancelled.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.statusCancelled,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.t('Sipariş verisi alınamadı'),
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Sunucudan veri gelmedi. Yeniden deneyerek ekranı tazeleyebilirsin.',
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary.copyWith(height: 1.5),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => onRetry(),
            child: Text(AppStrings.t('Tekrar yükle')),
          ),
        ],
      ),
    );
  }
}

class _OrdersMenuEmptyState extends StatelessWidget {
  const _OrdersMenuEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.inventory_2_rounded,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t('Henüz sipariş görünmüyor'),
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Kanal bağlantıları veri göndermeye başladığında bu alan otomatik dolacak.',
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

Color _channelColor(String channelName) {
  final normalized = channelName.toLowerCase();

  if (normalized.contains('trendyol')) return AppColors.channelTrendyol;
  if (normalized.contains('hepsiburada')) return AppColors.channelHepsiburada;
  if (normalized.contains('amazon')) return AppColors.channelAmazon;
  if (normalized.contains('n11')) return AppColors.channelN11;

  return AppColors.primary;
}
