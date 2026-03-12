// lib/features/orders/presentation/order_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order_status.dart';
import 'package:marketplace_ops/features/orders/infrastructure/orders_repository.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/design_system.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.order});

  final Order order;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen>
    with SingleTickerProviderStateMixin {
  late Order _order;
  DateFormat get _dateFormat =>
      DateFormat('dd MMMM yyyy, HH:mm', AppStrings.dateLocale);
  bool _isUpdatingStatus = false;
  late final OrdersRepository _ordersRepository;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _ordersRepository = OrdersRepository(ref.read(apiClientProvider));
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _getStatusColor() {
    final status = OrderStatusX.fromString(_order.status);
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

  IconData _getStatusIcon() {
    final status = OrderStatusX.fromString(_order.status);
    switch (status) {
      case OrderStatus.newOrder:
        return Icons.fiber_new_rounded;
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

  Color _getChannelColor() {
    final channel = _order.channel.toLowerCase();
    if (channel.contains('trendyol')) return AppColors.channelTrendyol;
    if (channel.contains('hepsiburada')) return AppColors.channelHepsiburada;
    if (channel.contains('amazon')) return AppColors.channelAmazon;
    if (channel.contains('n11')) return AppColors.channelN11;
    return AppColors.primary;
  }

  IconData _getChannelIcon() {
    final channel = _order.channel.toLowerCase();
    if (channel.contains('amazon')) return Icons.shopping_bag_rounded;
    if (channel.contains('trendyol')) return Icons.storefront_rounded;
    if (channel.contains('hepsiburada')) return Icons.local_mall_rounded;
    if (channel.contains('n11')) return Icons.sell_rounded;
    return Icons.inventory_2_rounded;
  }

  Color _heroBaseColor() =>
      Color.lerp(_getStatusColor(), const Color(0xFF0F172A), 0.5) ??
      _getStatusColor();

  Color _heroAccentColor() =>
      Color.lerp(_getStatusColor(), const Color(0xFF0B4F5A), 0.2) ??
      _getStatusColor();

  Color _surfaceBackgroundColor() => Color.alphaBlend(
    _getStatusColor().withValues(alpha: 0.035),
    const Color(0xFFF6F8FC),
  );

  Future<void> _changeStatus(String newStatus) async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageOrders)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageOrders,
      );
      return;
    }

    setState(() => _isUpdatingStatus = true);

    try {
      final updated = await _ordersRepository.updateStatus(
        id: _order.id,
        status: newStatus,
      );

      if (!mounted) return;

      setState(() {
        _order = updated;
        _isUpdatingStatus = false;
      });

      Navigator.of(context).pop(true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white),
              SizedBox(width: 12),
              Text(AppStrings.t('Sipariş durumu güncellendi')),
            ],
          ),
          backgroundColor: AppColors.secondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isUpdatingStatus = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('Durum güncellenemedi: $e')),
          backgroundColor: AppColors.statusCancelled,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      );
    }
  }

  void _showStatusSheet() {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageOrders)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageOrders,
      );
      return;
    }

    final statuses = [
      {
        'value': 'new',
        'label': 'Yeni',
        'icon': Icons.fiber_new_rounded,
        'color': AppColors.statusNew,
      },
      {
        'value': 'preparing',
        'label': 'İşleme Alındı',
        'icon': Icons.inventory_rounded,
        'color': AppColors.statusPreparing,
      },
      {
        'value': 'shipped',
        'label': 'Taşıma Durumunda',
        'icon': Icons.local_shipping_rounded,
        'color': AppColors.statusShipping,
      },
      {
        'value': 'delivered',
        'label': 'Teslim Edildi',
        'icon': Icons.check_circle_rounded,
        'color': AppColors.statusDelivered,
      },
      {
        'value': 'reshipment',
        'label': 'Yeniden Gönderim',
        'icon': Icons.repeat_rounded,
        'color': AppColors.statusReshipment,
      },
      {
        'value': 'on_hold',
        'label': 'Askıdaki Sipariş',
        'icon': Icons.pause_circle_filled_rounded,
        'color': AppColors.statusOnHold,
      },
      {
        'value': 'cancelled',
        'label': 'İptal',
        'icon': Icons.cancel_rounded,
        'color': AppColors.statusCancelled,
      },
      {
        'value': 'returned',
        'label': 'İade',
        'icon': Icons.assignment_return_rounded,
        'color': AppColors.statusCancelled,
      },
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(AppRadius.xl),
              topRight: Radius.circular(AppRadius.xl),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppSpacing.md),
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  AppStrings.t('Durumu Değiştir'),
                  style: AppTextStyles.heading3,
                ),
                const SizedBox(height: AppSpacing.lg),

                ...statuses.map(
                  (s) => _ModernStatusTile(
                    label: s['label'] as String,
                    icon: s['icon'] as IconData,
                    color: s['color'] as Color,
                    selected: _order.status == s['value'],
                    onTap: () => _changeStatus(s['value'] as String),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsState = ref.watch(settingsControllerProvider);
    final company = settingsState.companySettings;
    final totalQty = _order.items.fold<int>(0, (prev, e) => prev + e.quantity);
    final statusColor = _getStatusColor();
    final channelColor = _getChannelColor();
    final heroBaseColor = _heroBaseColor();
    final heroAccentColor = _heroAccentColor();
    final surfaceBackgroundColor = _surfaceBackgroundColor();

    return Scaffold(
      backgroundColor: surfaceBackgroundColor,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [surfaceBackgroundColor, const Color(0xFFFFFFFF)],
          ),
        ),
        child: CustomScrollView(
          slivers: [
            // Gradient App Bar
            SliverAppBar(
              expandedHeight: 248,
              pinned: true,
              backgroundColor: heroBaseColor,
              elevation: 0,
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      Icons.more_vert_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  onPressed: _showStatusSheet,
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        heroBaseColor,
                        heroAccentColor,
                        Color.lerp(
                              heroAccentColor,
                              const Color(0xFF0B7285),
                              0.18,
                            ) ??
                            heroAccentColor,
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 32,
                        right: -22,
                        child: Container(
                          width: 170,
                          height: 170,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                channelColor.withValues(alpha: 0.26),
                                Colors.white.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: -52,
                        bottom: 8,
                        child: Container(
                          width: 176,
                          height: 176,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.16),
                                Colors.white.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: -32,
                        right: -32,
                        bottom: -84,
                        child: Container(
                          height: 168,
                          decoration: BoxDecoration(
                            color: surfaceBackgroundColor,
                            borderRadius: BorderRadius.circular(48),
                          ),
                        ),
                      ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xl,
                            60,
                            AppSpacing.xl,
                            AppSpacing.xl,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Kanal ve Sipariş No
                              Row(
                                children: [
                                  // Kanal Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: channelColor,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _getChannelIcon(),
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _order.channel,
                                          style: AppTextStyles.caption.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  // Sipariş No
                                  GestureDetector(
                                    onTap: () {
                                      Clipboard.setData(
                                        ClipboardData(text: _order.orderNo),
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Row(
                                            children: [
                                              Icon(
                                                Icons.check_circle_rounded,
                                                color: Colors.white,
                                              ),
                                              SizedBox(width: 12),
                                              Text(
                                                AppStrings.t(
                                                  'Sipariş no kopyalandı',
                                                ),
                                              ),
                                            ],
                                          ),
                                          backgroundColor: AppColors.secondary,
                                          behavior: SnackBarBehavior.floating,
                                          duration: const Duration(seconds: 2),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.md,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.md,
                                        vertical: AppSpacing.xs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.16,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.md,
                                        ),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.1,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            AppStrings.t('#${_order.orderNo}'),
                                            style: AppTextStyles.caption
                                                .copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          const SizedBox(width: AppSpacing.xs),
                                          const Icon(
                                            Icons.copy_rounded,
                                            color: Colors.white,
                                            size: 12,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.lg),

                              // Toplam Tutar
                              Text(
                                AppStrings.t(
                                  '₺${_order.total.toStringAsFixed(2)}',
                                ),
                                style: AppTextStyles.heading1.copyWith(
                                  color: Colors.white,
                                  fontSize: 38,
                                  letterSpacing: -1.0,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),

                              // Status Badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.xl,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _getStatusIcon(),
                                      size: 14,
                                      color: statusColor,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      OrderStatusX.fromString(
                                        _order.status,
                                      ).displayName,
                                      style: AppTextStyles.caption.copyWith(
                                        color: statusColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _HeroMetaPill(
                                    icon: Icons.person_outline_rounded,
                                    label: _order.customerName,
                                  ),
                                  _HeroMetaPill(
                                    icon: Icons.shopping_bag_outlined,
                                    label: '$totalQty ürün',
                                  ),
                                  _HeroMetaPill(
                                    icon: Icons.schedule_rounded,
                                    label: DateFormat(
                                      'dd MMM, HH:mm',
                                      AppStrings.dateLocale,
                                    ).format(_order.createdAt),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Tab Bar
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickyTabBarDelegate(
                backgroundColor: surfaceBackgroundColor,
                statusColor: statusColor,
                tabBar: TabBar(
                  controller: _tabController,
                  labelColor: statusColor,
                  unselectedLabelColor: AppColors.textSecondary,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorPadding: const EdgeInsets.all(6),
                  indicator: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white,
                        statusColor.withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.14),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  labelStyle: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  tabs: [
                    Tab(
                      icon: Icon(Icons.dashboard_customize_rounded, size: 18),
                      text: AppStrings.t('Detaylar'),
                    ),
                    Tab(
                      icon: Icon(Icons.timeline_rounded, size: 18),
                      text: AppStrings.t('Timeline'),
                    ),
                  ],
                ),
              ),
            ),

            // Tab İçeriği
            SliverFillRemaining(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildDetailsTab(totalQty, company),
                  _buildTimelineTab(),
                ],
              ),
            ),
          ],
        ),
      ),

      // Bottom Action Bar - Dinamik Butonlar
      bottomNavigationBar: _buildBottomActionBar(),
    );
  }

  Widget _buildDetailsTab(int totalQty, dynamic company) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Müşteri Bilgileri
          _buildSectionCard(
            title: 'Müşteri Bilgileri',
            icon: Icons.person_rounded,
            color: AppColors.primary,
            children: [
              _buildInfoRow(
                Icons.person_outline_rounded,
                'Ad Soyad',
                _order.customerName,
              ),
              const Divider(height: AppSpacing.xxl),
              _buildInfoRow(
                Icons.calendar_today_rounded,
                'Sipariş Tarihi',
                _dateFormat.format(_order.createdAt),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // Ürünler
          _buildSectionCard(
            title: 'Ürünler ($totalQty adet)',
            icon: Icons.shopping_bag_rounded,
            color: AppColors.secondary,
            padding: EdgeInsets.zero,
            children: [
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _order.items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = _order.items[index];
                  return _buildProductItem(item);
                },
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // Toplam Tutar
          _buildSectionCard(
            title: 'Özet',
            icon: Icons.receipt_long_rounded,
            color: _getStatusColor(),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.t('Toplam Tutar'),
                    style: AppTextStyles.subtitle,
                  ),
                  Text(
                    AppStrings.t('₺${_order.total.toStringAsFixed(2)}'),
                    style: AppTextStyles.heading2.copyWith(
                      color: _getStatusColor(),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // E-Fatura Bilgisi
          if (company != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      Icons.info_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      company.autoInvoiceForMarketplaceOrders
                          ? 'E-fatura otomatik kesilecek'
                          : 'Fatura manuel oluşturulacak',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.xxxl),
        ],
      ),
    );
  }

  Widget _buildTimelineTab() {
    final statusColor = _getStatusColor();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t('Operasyon Akışı'),
            style: AppTextStyles.small.copyWith(
              color: statusColor,
              letterSpacing: 2.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildStatusTimeline(),
          const SizedBox(height: AppSpacing.xxl),

          Text(AppStrings.t('Sipariş Geçmişi'), style: AppTextStyles.heading3),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppStrings.t(
              'Siparişin operasyon boyunca geçtiği tüm adımlar burada görünür.',
            ),
            style: AppTextStyles.caption.copyWith(height: 1.5),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Mock timeline items
          _buildTimelineItem(
            'Sipariş Oluşturuldu',
            _dateFormat.format(_order.createdAt),
            Icons.add_circle_rounded,
            AppColors.primary,
            true,
          ),
          _buildTimelineItem(
            'Ödeme Onaylandı',
            _dateFormat.format(
              _order.createdAt.add(const Duration(minutes: 5)),
            ),
            Icons.payments_rounded,
            AppColors.secondary,
            true,
          ),
          _buildTimelineItem(
            'Hazırlanıyor',
            _dateFormat.format(_order.createdAt.add(const Duration(hours: 1))),
            Icons.inventory_rounded,
            AppColors.statusPreparing,
            _order.status != 'new',
          ),
          _buildTimelineItem(
            'Kargoya Verildi',
            'Bekleniyor',
            Icons.local_shipping_rounded,
            AppColors.statusShipping,
            false,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
    EdgeInsets padding = const EdgeInsets.all(AppSpacing.lg),
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.1),
                  color.withValues(alpha: 0.03),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    AppStrings.t(title),
                    style: AppTextStyles.heading3.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Content
          Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, size: 20, color: AppColors.textSecondary),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.t(label), style: AppTextStyles.caption),
              const SizedBox(height: AppSpacing.xs),
              Text(
                value,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductItem(dynamic item) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFF1F5F9), Color(0xFFE2E8F0)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                color: Color(0xFF64748B),
                size: 28,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AppStrings.t('SKU: ${item.sku}'),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          AppStrings.t('${item.quantity}x'),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        AppStrings.t('₺${item.lineTotal.toStringAsFixed(2)}'),
                        style: AppTextStyles.subtitle.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w800,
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

  Widget _buildStatusTimeline() {
    final statuses = [
      {'value': 'new', 'label': 'Yeni', 'icon': Icons.fiber_new_rounded},
      {
        'value': 'preparing',
        'label': 'Hazırlanıyor',
        'icon': Icons.inventory_rounded,
      },
      {
        'value': 'shipped',
        'label': 'Kargoda',
        'icon': Icons.local_shipping_rounded,
      },
      {
        'value': 'delivered',
        'label': 'Teslim',
        'icon': Icons.check_circle_rounded,
      },
    ];

    final currentIndex = statuses.indexWhere(
      (s) => s['value'] == _order.status,
    );
    final isCancelled =
        _order.status == 'cancelled' || _order.status == 'returned';
    final statusColor = _getStatusColor();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            statusColor.withValues(alpha: 0.12),
            Colors.white,
            _getChannelColor().withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: statusColor.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: isCancelled
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.statusCancelled.withValues(
                          alpha: 0.12,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        _order.status == 'cancelled'
                            ? Icons.cancel_rounded
                            : Icons.assignment_return_rounded,
                        color: AppColors.statusCancelled,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.t('Akış Sonlandırıldı'),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppStrings.t(
                              _order.status == 'cancelled'
                                  ? 'Sipariş İptal Edildi'
                                  : 'Sipariş İade Edildi',
                            ),
                            style: AppTextStyles.heading3.copyWith(
                              color: AppColors.statusCancelled,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        _getStatusIcon(),
                        color: statusColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.t('Anlık Durum'),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            OrderStatusX.fromString(_order.status).displayName,
                            style: AppTextStyles.heading3.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Text(
                        '${currentIndex + 1}/${statuses.length}',
                        style: AppTextStyles.caption.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(statuses.length * 2 - 1, (railIndex) {
                    if (railIndex.isOdd) {
                      final connectorIndex = (railIndex - 1) ~/ 2;
                      final isConnectorActive = connectorIndex < currentIndex;

                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(top: 20),
                          height: 2,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isConnectorActive
                                  ? [
                                      statusColor.withValues(alpha: 0.38),
                                      statusColor.withValues(alpha: 0.14),
                                    ]
                                  : [
                                      AppColors.border,
                                      AppColors.border.withValues(alpha: 0.4),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    }

                    final index = railIndex ~/ 2;
                    final status = statuses[index];
                    final isCompleted = index <= currentIndex;
                    final isActive = index == currentIndex;

                    return Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: AppDurations.fast,
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? statusColor
                                  : isCompleted
                                  ? statusColor.withValues(alpha: 0.14)
                                  : Colors.white.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isCompleted
                                    ? statusColor.withValues(alpha: 0.22)
                                    : AppColors.border,
                              ),
                              boxShadow: isActive
                                  ? [
                                      BoxShadow(
                                        color: statusColor.withValues(
                                          alpha: 0.18,
                                        ),
                                        blurRadius: 18,
                                        offset: const Offset(0, 8),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Icon(
                              status['icon'] as IconData,
                              size: 20,
                              color: isActive
                                  ? Colors.white
                                  : isCompleted
                                  ? statusColor
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            AppStrings.t(status['label'] as String),
                            style: AppTextStyles.small.copyWith(
                              color: isCompleted
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              fontWeight: isActive
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              height: 1.3,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            ),
    );
  }

  Widget _buildTimelineItem(
    String title,
    String time,
    IconData icon,
    Color color,
    bool isCompleted, {
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isCompleted
                    ? color.withValues(alpha: 0.12)
                    : Colors.white.withValues(alpha: 0.74),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCompleted
                      ? color.withValues(alpha: 0.18)
                      : AppColors.border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                    blurRadius: 14,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 18,
                color: isCompleted ? color : AppColors.textSecondary,
              ),
            ),
            if (!isLast)
              Container(
                width: 3,
                height: 56,
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isCompleted
                        ? [
                            color.withValues(alpha: 0.34),
                            color.withValues(alpha: 0.08),
                          ]
                        : [
                            AppColors.border,
                            AppColors.border.withValues(alpha: 0.35),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
          ],
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isCompleted
                    ? [color.withValues(alpha: 0.08), Colors.white]
                    : [
                        Colors.white.withValues(alpha: 0.92),
                        const Color(0xFFF8FAFC),
                      ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isCompleted
                    ? color.withValues(alpha: 0.16)
                    : AppColors.border,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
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
                        AppStrings.t(title),
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isCompleted ? color : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? color.withValues(alpha: 0.12)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        AppStrings.t(isCompleted ? 'Tamamlandı' : 'Bekliyor'),
                        style: AppTextStyles.small.copyWith(
                          color: isCompleted ? color : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.t(time),
                  style: AppTextStyles.caption.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    bool isLoading,
    VoidCallback? onTap,
  ) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.8)],
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppShadows.gradient(color),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isLoading ? null : onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, color: Colors.white, size: 20),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            AppStrings.t(label),
                            style: AppTextStyles.body.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionBar() {
    final status = OrderStatusX.fromString(_order.status);

    // Sipariş durumuna göre butonları belirle
    List<Widget> buttons = [];

    switch (status) {
      case OrderStatus.newOrder:
        // Yeni sipariş: İptal ve Onayla
        buttons = [
          Expanded(
            child: _buildActionButton(
              'İptal Et',
              Icons.cancel_rounded,
              AppColors.statusCancelled,
              _isUpdatingStatus,
              () => _changeStatus('cancelled'),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: _buildActionButton(
              'Siparişi Onayla',
              Icons.check_circle_rounded,
              AppColors.secondary,
              _isUpdatingStatus,
              () => _changeStatus('preparing'),
            ),
          ),
        ];
        break;

      case OrderStatus.preparing:
        // Hazırlanıyor: İptal ve Kargoya Ver
        buttons = [
          Expanded(
            child: _buildActionButton(
              'İptal Et',
              Icons.cancel_rounded,
              AppColors.statusCancelled,
              _isUpdatingStatus,
              () => _changeStatus('cancelled'),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: _buildActionButton(
              'Kargoya Ver',
              Icons.local_shipping_rounded,
              AppColors.statusShipping,
              _isUpdatingStatus,
              () => _changeStatus('shipped'),
            ),
          ),
        ];
        break;

      case OrderStatus.shipped:
      case OrderStatus.reshipment:
        // Kargoda: Teslim Edildi butonu
        buttons = [
          Expanded(
            child: _buildActionButton(
              'Teslim Edildi',
              Icons.check_circle_rounded,
              AppColors.statusDelivered,
              _isUpdatingStatus,
              () => _changeStatus('delivered'),
            ),
          ),
        ];
        break;

      case OrderStatus.delivered:
      case OrderStatus.onHold:
      case OrderStatus.cancelled:
      case OrderStatus.returned:
        // Tamamlanmış siparişler - Buton yok, sadece bilgi
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: _getStatusColor().withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: _getStatusColor().withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_getStatusIcon(), color: _getStatusColor(), size: 20),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      status.displayName,
                      style: AppTextStyles.subtitle.copyWith(
                        color: _getStatusColor(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(children: buttons),
        ),
      ),
    );
  }
}

// Modern Status Tile Widget
class _ModernStatusTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _ModernStatusTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : AppColors.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Text(
                AppStrings.t(label),
                style: AppTextStyles.body.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  color: selected ? color : AppColors.textPrimary,
                ),
              ),
            ),
            if (selected)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroMetaPill extends StatelessWidget {
  const _HeroMetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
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

// Sticky Tab Bar Delegate
class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  static const double _verticalPadding = AppSpacing.sm + AppSpacing.xs;

  final Color backgroundColor;
  final Color statusColor;
  final TabBar tabBar;

  _StickyTabBarDelegate({
    required this.backgroundColor,
    required this.statusColor,
    required this.tabBar,
  });

  @override
  double get minExtent => tabBar.preferredSize.height + _verticalPadding;

  @override
  double get maxExtent => tabBar.preferredSize.height + _verticalPadding;

  @override
  Widget build(context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: statusColor.withValues(alpha: 0.1)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: tabBar,
      ),
    );
  }

  @override
  bool shouldRebuild(_StickyTabBarDelegate oldDelegate) => false;
}
