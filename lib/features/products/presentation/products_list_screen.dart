import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/products/application/products_controller.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product_channel_stock.dart';
import 'package:marketplace_ops/features/products/presentation/product_add_screen.dart';
import 'package:marketplace_ops/features/products/presentation/product_detail_screen.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class ProductsListScreen extends ConsumerStatefulWidget {
  const ProductsListScreen({super.key});

  @override
  ConsumerState<ProductsListScreen> createState() => _ProductsListScreenState();
}

class _ProductsListScreenState extends ConsumerState<ProductsListScreen> {
  final _searchCtrl = TextEditingController();
  final _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  );

  bool _isGridView = true;
  String _stockFilter = 'all';

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadProducts);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() {
    return ref.read(productsControllerProvider.notifier).loadProducts();
  }

  Future<void> _openProduct(Product product) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)),
    );

    if (!mounted) return;
    await _loadProducts();
  }

  Future<void> _openCreateProduct() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageProducts)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageProducts,
      );
      return;
    }

    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const ProductAddScreen()));

    if (!mounted || created != true) return;
    await _loadProducts();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('Ürün eklendi')),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<Product> _applySearchFilter(List<Product> products, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return products;

    return products.where((product) {
      final firstChannel = product.channelStocks.isEmpty
          ? ''
          : product.channelStocks.first.channelName.toLowerCase();

      return product.name.toLowerCase().contains(normalized) ||
          product.sku.toLowerCase().contains(normalized) ||
          (product.barcode ?? '').toLowerCase().contains(normalized) ||
          (product.category ?? '').toLowerCase().contains(normalized) ||
          firstChannel.contains(normalized);
    }).toList();
  }

  List<Product> _applyStockFilter(List<Product> products) {
    switch (_stockFilter) {
      case 'low':
        return products
            .where(
              (product) => product.totalStock > 0 && product.totalStock <= 10,
            )
            .toList();
      case 'out':
        return products.where((product) => product.totalStock == 0).toList();
      default:
        return products;
    }
  }

  _InventoryStats _buildStats(List<Product> products) {
    final lowStockCount = products
        .where((product) => product.totalStock > 0 && product.totalStock <= 10)
        .length;
    final outOfStockCount = products
        .where((product) => product.totalStock == 0)
        .length;
    final totalValue = products.fold<double>(
      0,
      (sum, product) => sum + (product.basePrice * product.totalStock),
    );

    final activeChannelListings = products.fold<int>(
      0,
      (sum, product) =>
          sum +
          product.channelStocks.where((channel) => channel.isActive).length,
    );

    final categoryCount = products
        .map((product) => (product.category ?? '').trim())
        .where((category) => category.isNotEmpty)
        .toSet()
        .length;

    return _InventoryStats(
      totalCount: products.length,
      lowStockCount: lowStockCount,
      outOfStockCount: outOfStockCount,
      totalValue: totalValue,
      activeChannelListings: activeChannelListings,
      categoryCount: categoryCount,
    );
  }

  int _gridCountForWidth(double width) {
    if (width >= 1200) return 4;
    if (width >= 760) return 3;
    return 2;
  }

  double _gridAspectRatioForWidth(double width) {
    if (width >= 1200) return 0.86;
    if (width >= 760) return 0.78;
    return 0.68;
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(productsControllerProvider.notifier);
    final state = ref.watch(productsControllerProvider);
    final authState = ref.watch(authControllerProvider);
    final allProducts = state.products;
    final searchedProducts = _applySearchFilter(allProducts, state.searchQuery);
    final visibleProducts = _applyStockFilter(searchedProducts);
    final stats = _buildStats(allProducts);

    if (state.isLoading && allProducts.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: const SafeArea(child: _ProductsLoadingState()),
      );
    }

    if (state.errorMessage != null && allProducts.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: SafeArea(
          child: _ProductsErrorState(
            message: state.errorMessage!,
            onRetry: _loadProducts,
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
              top: -110,
              right: -70,
              child: _BackgroundOrb(
                size: 240,
                colors: [Color(0x4410B981), Color(0x0010B981)],
              ),
            ),
            const Positioned(
              top: 190,
              left: -80,
              child: _BackgroundOrb(
                size: 210,
                colors: [Color(0x33059669), Color(0x00059669)],
              ),
            ),
            const Positioned(
              bottom: 140,
              right: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x220F766E), Color(0x000F766E)],
              ),
            ),
            RefreshIndicator(
              color: AppColors.secondary,
              onRefresh: _loadProducts,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final gridCount = _gridCountForWidth(width);
                  final gridAspectRatio = _gridAspectRatioForWidth(width);

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverSafeArea(
                        sliver: SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate.fixed([
                              _ProductsTopBar(
                                canManageProducts: authState.hasPermission(
                                  AppPermission.manageProducts,
                                ),
                                isGridView: _isGridView,
                                isRefreshing:
                                    state.isLoading && allProducts.isNotEmpty,
                                onToggleLayout: () {
                                  setState(() => _isGridView = !_isGridView);
                                },
                                onAddProduct: _openCreateProduct,
                                onRefresh: _loadProducts,
                              ),
                              const SizedBox(height: 22),
                              _ProductsHero(
                                stats: stats,
                                currencyFormat: _currencyFormat,
                                visibleCount: visibleProducts.length,
                                hasSearch: state.searchQuery.trim().isNotEmpty,
                                stockFilter: _stockFilter,
                              ),
                              if (state.errorMessage != null &&
                                  allProducts.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _InlineIssueBanner(
                                  message:
                                      'Son yenilemede sorun oluştu. Elde kalan son ürün verisi gösteriliyor.',
                                  onRetry: _loadProducts,
                                ),
                              ],
                              const SizedBox(height: 18),
                              _SignalRow(
                                items: [
                                  _SignalItem(
                                    label: 'Aktif listeleme',
                                    value: '${stats.activeChannelListings}',
                                    color: const Color(0xFF0F766E),
                                    icon: Icons.storefront_rounded,
                                  ),
                                  _SignalItem(
                                    label: 'Kategori',
                                    value: '${stats.categoryCount}',
                                    color: const Color(0xFF2563EB),
                                    icon: Icons.category_rounded,
                                  ),
                                  _SignalItem(
                                    label: 'Görünen ürün',
                                    value: '${visibleProducts.length}',
                                    color: const Color(0xFF10B981),
                                    icon: Icons.visibility_rounded,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),
                              _SearchAndFilterPanel(
                                searchController: _searchCtrl,
                                searchQuery: state.searchQuery,
                                stockFilter: _stockFilter,
                                stats: stats,
                                onQueryChanged: controller.setSearchQuery,
                                onClearQuery: () {
                                  _searchCtrl.clear();
                                  controller.setSearchQuery('');
                                },
                                onFilterChanged: (value) {
                                  setState(() => _stockFilter = value);
                                },
                              ),
                              const SizedBox(height: 22),
                              _SectionHeader(
                                eyebrow: 'KATALOG AKIŞI',
                                title: 'Ürün görünümü',
                                subtitle:
                                    'Kartlarda stok seviyesi, kanal yoğunluğu, kategori ve birim fiyat birlikte görünür.',
                              ),
                              const SizedBox(height: 14),
                            ]),
                          ),
                        ),
                      ),
                      if (visibleProducts.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 128),
                            child: _ProductsEmptyState(
                              message: state.searchQuery.trim().isNotEmpty
                                  ? 'Aramaya veya stok filtresine uygun ürün bulunamadı.'
                                  : 'Bu görünümde ürün bulunmuyor.',
                            ),
                          ),
                        )
                      else if (_isGridView)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
                          sliver: SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: gridCount,
                                  mainAxisSpacing: 14,
                                  crossAxisSpacing: 14,
                                  childAspectRatio: gridAspectRatio,
                                ),
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final product = visibleProducts[index];
                              return _ProductGridTile(
                                product: product,
                                currencyFormat: _currencyFormat,
                                onTap: () => _openProduct(product),
                              );
                            }, childCount: visibleProducts.length),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final product = visibleProducts[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _ProductListTile(
                                  product: product,
                                  currencyFormat: _currencyFormat,
                                  onTap: () => _openProduct(product),
                                ),
                              );
                            }, childCount: visibleProducts.length),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryStats {
  const _InventoryStats({
    required this.totalCount,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.totalValue,
    required this.activeChannelListings,
    required this.categoryCount,
  });

  final int totalCount;
  final int lowStockCount;
  final int outOfStockCount;
  final double totalValue;
  final int activeChannelListings;
  final int categoryCount;
}

class _ProductsTopBar extends StatelessWidget {
  const _ProductsTopBar({
    required this.canManageProducts,
    required this.isGridView,
    required this.isRefreshing,
    required this.onToggleLayout,
    required this.onAddProduct,
    required this.onRefresh,
  });

  final bool canManageProducts;
  final bool isGridView;
  final bool isRefreshing;
  final VoidCallback onToggleLayout;
  final Future<void> Function() onAddProduct;
  final Future<void> Function() onRefresh;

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
                AppStrings.t('Ürünler'),
                style: AppTextStyles.heading1.copyWith(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.t(
                  'Katalog, stok riski ve kanal kapsamasını tek yüzeyde yönet.',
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
        _TopActionButton(
          icon: isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded,
          onTap: onToggleLayout,
        ),
        const SizedBox(width: 8),
        _TopActionButton(
          icon: isRefreshing ? Icons.sync_rounded : Icons.refresh_rounded,
          onTap: isRefreshing ? null : () => onRefresh(),
          isSpinning: isRefreshing,
        ),
        const SizedBox(width: 8),
        _TopActionButton(
          icon: Icons.add_rounded,
          onTap: canManageProducts ? () => onAddProduct() : null,
          isPrimary: true,
        ),
      ],
    );
  }
}

class _TopActionButton extends StatelessWidget {
  const _TopActionButton({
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
                colors: [Color(0xFF0F766E), Color(0xFF10B981)],
              )
            : null,
        color: isPrimary ? null : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPrimary
              ? Colors.transparent
              : AppColors.border.withValues(alpha: 0.92),
        ),
        boxShadow: [
          BoxShadow(
            color:
                (isPrimary ? const Color(0xFF10B981) : const Color(0xFF0F172A))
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
        tooltip: AppStrings.t('Aksiyon'),
      ),
    );
  }
}

class _ProductsHero extends StatelessWidget {
  const _ProductsHero({
    required this.stats,
    required this.currencyFormat,
    required this.visibleCount,
    required this.hasSearch,
    required this.stockFilter,
  });

  final _InventoryStats stats;
  final NumberFormat currencyFormat;
  final int visibleCount;
  final bool hasSearch;
  final String stockFilter;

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
            top: -24,
            right: -2,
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
                  AppStrings.t('KATALOG KOMUTA'),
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
                  'Stok baskısı ve ürün hacmi tek bakışta netleşsin.',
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
                  'Düşük stok, stoksuz ürün ve toplam envanter değeri aynı blokta görünür olsun.',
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
                      label: 'Toplam ürün',
                      value: '${stats.totalCount}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Düşük stok',
                      value: '${stats.lowStockCount}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Stok yok',
                      value: '${stats.outOfStockCount}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                      child: _HeroDetail(
                        label: 'Envanter değeri',
                        value: currencyFormat.format(stats.totalValue),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 34,
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    Expanded(
                      child: _HeroDetail(
                        label: 'Görünen ürün',
                        value: '$visibleCount kayıt',
                      ),
                    ),
                    const SizedBox(width: 14),
                    _StatusLabel(
                      text: hasSearch
                          ? 'Arama aktif'
                          : stockFilter == 'all'
                          ? 'Tüm stok'
                          : stockFilter == 'low'
                          ? 'Düşük stok'
                          : 'Stok yok',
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

class _HeroDetail extends StatelessWidget {
  const _HeroDetail({required this.label, required this.value});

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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SignalItem {
  const _SignalItem({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;
}

class _SignalRow extends StatelessWidget {
  const _SignalRow({required this.items});

  final List<_SignalItem> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          Expanded(child: _SignalCard(item: items[i])),
          if (i != items.length - 1) const SizedBox(width: 12),
        ],
      ],
    );
  }
}

class _SignalCard extends StatelessWidget {
  const _SignalCard({required this.item});

  final _SignalItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: item.color.withValues(alpha: 0.14)),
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
              color: item.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(item.icon, size: 20, color: item.color),
          ),
          const SizedBox(height: 14),
          Text(
            item.value,
            style: AppTextStyles.heading2.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.t(item.label),
            style: AppTextStyles.caption.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _SearchAndFilterPanel extends StatelessWidget {
  const _SearchAndFilterPanel({
    required this.searchController,
    required this.searchQuery,
    required this.stockFilter,
    required this.stats,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.onFilterChanged,
  });

  final TextEditingController searchController;
  final String searchQuery;
  final String stockFilter;
  final _InventoryStats stats;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final ValueChanged<String> onFilterChanged;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.t('Arama ve stok filtreleri'),
                  style: AppTextStyles.subtitle.copyWith(fontSize: 18),
                ),
              ),
              Text(
                AppStrings.t('${stats.totalCount} katalog kaydı'),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: searchController,
            onChanged: onQueryChanged,
            decoration: InputDecoration(
              hintText: AppStrings.t('Ürün adı, SKU, kategori veya kanal ara'),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.secondary,
              ),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: onClearQuery,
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
                  color: AppColors.secondary,
                  width: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChoiceChip(
                label: 'Tümü',
                count: stats.totalCount,
                color: AppColors.secondary,
                isSelected: stockFilter == 'all',
                onTap: () => onFilterChanged('all'),
              ),
              _FilterChoiceChip(
                label: 'Düşük stok',
                count: stats.lowStockCount,
                color: const Color(0xFFF59E0B),
                isSelected: stockFilter == 'low',
                onTap: () => onFilterChanged('low'),
              ),
              _FilterChoiceChip(
                label: 'Stok yok',
                count: stats.outOfStockCount,
                color: const Color(0xFFEF4444),
                isSelected: stockFilter == 'out',
                onTap: () => onFilterChanged('out'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChoiceChip extends StatelessWidget {
  const _FilterChoiceChip({
    required this.label,
    required this.count,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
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
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.t(label),
                style: AppTextStyles.caption.copyWith(
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.18)
                      : color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  AppStrings.t('$count'),
                  style: AppTextStyles.small.copyWith(
                    color: isSelected ? Colors.white : color,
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

class _ProductGridTile extends StatelessWidget {
  const _ProductGridTile({
    required this.product,
    required this.currencyFormat,
    required this.onTap,
  });

  final Product product;
  final NumberFormat currencyFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stockColor = _stockColor(product.totalStock);
    final stockLabel = _stockLabel(product.totalStock);
    final activeChannels = _activeChannels(product.channelStocks);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.98),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: stockColor.withValues(alpha: 0.14)),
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
              Expanded(
                flex: 4,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        margin: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: _ProductArtwork(product: product),
                      ),
                    ),
                    Positioned(
                      top: 20,
                      left: 20,
                      child: _OverlayBadge(
                        icon: Icons.storefront_rounded,
                        label: '${activeChannels.length} kanal',
                        color: const Color(0xFF2563EB),
                      ),
                    ),
                    Positioned(
                      top: 20,
                      right: 20,
                      child: _OverlayBadge(
                        icon: product.totalStock == 0
                            ? Icons.remove_shopping_cart_rounded
                            : Icons.inventory_2_rounded,
                        label: '${product.totalStock}',
                        color: stockColor,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 7,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if ((product.category ?? '').trim().isNotEmpty)
                        _CategoryBadge(label: product.category!),
                      if ((product.category ?? '').trim().isNotEmpty)
                        const SizedBox(height: 8),
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.heading3.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.sku,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            currencyFormat.format(product.basePrice),
                            style: AppTextStyles.heading3.copyWith(
                              color: const Color(0xFF2563EB),
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              stockLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: AppTextStyles.caption.copyWith(
                                color: stockColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.t(
                          '${product.totalStock} adet · ${activeChannels.length} kanal',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.small.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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

class _ProductListTile extends StatelessWidget {
  const _ProductListTile({
    required this.product,
    required this.currencyFormat,
    required this.onTap,
  });

  final Product product;
  final NumberFormat currencyFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stockColor = _stockColor(product.totalStock);
    final activeChannels = _activeChannels(product.channelStocks);
    final topChannels = activeChannels
        .take(2)
        .map((channel) => channel.channelName)
        .toList();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.98),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: stockColor.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: _ProductArtwork(product: product),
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
                                  product.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.heading3.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    height: 1.12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  product.sku,
                                  style: AppTextStyles.caption.copyWith(
                                    fontWeight: FontWeight.w600,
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
                              color: stockColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: stockColor,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MiniPill(
                            label: _stockLabel(product.totalStock),
                            color: stockColor,
                          ),
                          _MiniPill(
                            label: '${activeChannels.length} aktif kanal',
                            color: const Color(0xFF2563EB),
                          ),
                          if ((product.category ?? '').trim().isNotEmpty)
                            _MiniPill(
                              label: product.category!,
                              color: const Color(0xFF64748B),
                            ),
                        ],
                      ),
                      if (topChannels.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          topChannels.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.small.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _DetailMetric(
                              label: 'Birim fiyat',
                              value: currencyFormat.format(product.basePrice),
                            ),
                          ),
                          Expanded(
                            child: _DetailMetric(
                              label: 'Toplam stok',
                              value: '${product.totalStock}',
                              alignEnd: true,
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
        ),
      ),
    );
  }
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t(label),
          style: AppTextStyles.small.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTextStyles.subtitle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ProductArtwork extends StatelessWidget {
  const _ProductArtwork({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    if ((product.imageUrl ?? '').trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.network(
          product.imageUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _ArtworkFallback(product: product),
        ),
      );
    }

    return _ArtworkFallback(product: product);
  }
}

class _ArtworkFallback extends StatelessWidget {
  const _ArtworkFallback({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final seed = product.name.isNotEmpty ? product.name.codeUnitAt(0) : 0;
    final colorA = seed.isEven
        ? const Color(0xFFDBEAFE)
        : const Color(0xFFD1FAE5);
    final colorB = seed.isEven
        ? const Color(0xFFEDE9FE)
        : const Color(0xFFECFCCB);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorA, colorB],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  product.name.isNotEmpty ? product.name[0].toUpperCase() : 'U',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              product.sku,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.small.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverlayBadge extends StatelessWidget {
  const _OverlayBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.small.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        AppStrings.t(label),
        style: AppTextStyles.small.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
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

class _ProductsLoadingState extends StatelessWidget {
  const _ProductsLoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        SizedBox(height: 8),
        _LoadingBar(widthFactor: 0.36, height: 18),
        SizedBox(height: 20),
        _LoadingBox(height: 228),
        SizedBox(height: 18),
        _LoadingBox(height: 132),
        SizedBox(height: 18),
        _LoadingBox(height: 280),
        SizedBox(height: 14),
        _LoadingBox(height: 280),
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

class _ProductsErrorState extends StatelessWidget {
  const _ProductsErrorState({required this.message, required this.onRetry});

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
                AppStrings.t('Ürün akışı alınamadı'),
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

class _ProductsEmptyState extends StatelessWidget {
  const _ProductsEmptyState({required this.message});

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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.inventory_2_rounded,
              color: AppColors.secondary,
              size: 34,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            AppStrings.t(message),
            textAlign: TextAlign.center,
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Arama ve stok filtresini gevşeterek daha geniş ürün sonucu görebilirsin.',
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

List<ProductChannelStock> _activeChannels(List<ProductChannelStock> channels) {
  return channels.where((channel) => channel.isActive).toList(growable: false);
}

Color _stockColor(int totalStock) {
  if (totalStock == 0) return const Color(0xFFEF4444);
  if (totalStock <= 10) return const Color(0xFFF59E0B);
  return const Color(0xFF16A34A);
}

String _stockLabel(int totalStock) {
  if (totalStock == 0) return AppStrings.t('Stok yok');
  if (totalStock <= 10) return AppStrings.t('Düşük stok');
  return AppStrings.t('Sağlıklı stok');
}
