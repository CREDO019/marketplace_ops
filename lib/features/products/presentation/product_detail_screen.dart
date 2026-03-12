import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/products/application/products_controller.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product_channel_stock.dart';
import 'package:marketplace_ops/features/products/presentation/product_add_screen.dart';
import 'package:marketplace_ops/features/warehouse/application/picking_controller.dart';
import 'package:marketplace_ops/features/warehouse/application/warehouse_network_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/product_warehouse_stock.dart';
import 'package:marketplace_ops/features/warehouse/presentation/stock_movement_history_screen.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.product});

  final Product product;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  final _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  );

  Product? _product;
  bool _isUpdatingStock = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  @override
  void didUpdateWidget(covariant ProductDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) {
      _product = widget.product;
    }
  }

  Product get _currentProduct => _product ?? widget.product;

  Future<void> _copySku() async {
    await Clipboard.setData(ClipboardData(text: _currentProduct.sku));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('SKU kopyalandı')),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _onEditProduct() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageProducts)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageProducts,
      );
      return;
    }

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProductAddScreen(initialProduct: _currentProduct),
      ),
    );

    if (!mounted || updated != true) return;

    await ref.read(productsControllerProvider.notifier).loadProducts();
    if (!mounted) return;

    final next = _findCurrentProductFromState();
    if (next != null) {
      setState(() {
        _product = next;
      });
    }
  }

  Product? _findCurrentProductFromState() {
    for (final product in ref.read(productsControllerProvider).products) {
      if (product.id == _currentProduct.id) return product;
    }
    return null;
  }

  Future<void> _openStockHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StockMovementHistoryScreen(
          productId: _currentProduct.id,
          productName: _currentProduct.name,
          sku: _currentProduct.sku,
        ),
      ),
    );
  }

  Future<void> _openStockUpdateSheet() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageWarehouses)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageWarehouses,
      );
      return;
    }

    final payload = await showModalBottomSheet<_StockUpdatePayload>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (context) {
        return _StockUpdateSheet(
          productName: _currentProduct.name,
          currentStock: _currentProduct.totalStock,
        );
      },
    );

    if (!mounted || payload == null) return;
    await _applyStockUpdate(payload);
  }

  Future<void> _applyStockUpdate(_StockUpdatePayload payload) async {
    if (_isUpdatingStock || payload.delta == 0) return;

    setState(() => _isUpdatingStock = true);

    final controller = ref.read(productsControllerProvider.notifier);
    final warehouseRepository = ref.read(warehouseRepositoryProvider);

    try {
      final hasStructuredInventory = await warehouseRepository
          .hasStructuredInventory(_currentProduct.id);

      if (hasStructuredInventory) {
        final nextTotal = await warehouseRepository
            .applyStructuredStockAdjustment(
              productId: _currentProduct.id,
              sku: _currentProduct.sku,
              quantity: payload.delta,
              source: payload.source,
              note: payload.note,
            );

        ref.invalidate(productWarehouseStocksProvider(_currentProduct.id));
        await controller.loadProducts();
        if (!mounted) return;

        final next = _findCurrentProductFromState();
        setState(() {
          _product =
              next ??
              Product(
                id: _currentProduct.id,
                sku: _currentProduct.sku,
                barcode: _currentProduct.barcode,
                name: _currentProduct.name,
                imageUrl: _currentProduct.imageUrl,
                category: _currentProduct.category,
                totalStock: nextTotal,
                basePrice: _currentProduct.basePrice,
                channelStocks: _currentProduct.channelStocks,
              );
          _isUpdatingStock = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.t('Stok güncellendi')),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.secondary,
          ),
        );
        return;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUpdatingStock = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(e.toString().replaceFirst('Exception: ', '')),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      return;
    }

    final adjustedChannelStocks = _rebalanceChannelStocks(payload.delta);

    final ok = await controller.updateProduct(
      id: _currentProduct.id,
      name: _currentProduct.name,
      sku: _currentProduct.sku,
      barcode: _currentProduct.barcode,
      price: _currentProduct.basePrice,
      stock: payload.nextStock,
      category: _currentProduct.category,
      imageUrl: _currentProduct.imageUrl,
      channelStocks: adjustedChannelStocks,
    );

    if (!mounted) return;

    if (!ok) {
      setState(() => _isUpdatingStock = false);
      final state = ref.read(productsControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(state.errorMessage ?? 'Stok güncellenemedi'),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      return;
    }

    String? movementError;
    try {
      await warehouseRepository.recordStockAdjustment(
        productId: _currentProduct.id,
        quantity: payload.delta,
        source: payload.source,
        note: payload.note,
      );
    } catch (e) {
      movementError = e.toString();
    }

    if (!mounted) return;

    setState(() {
      _product = Product(
        id: _currentProduct.id,
        sku: _currentProduct.sku,
        barcode: _currentProduct.barcode,
        name: _currentProduct.name,
        imageUrl: _currentProduct.imageUrl,
        category: _currentProduct.category,
        totalStock: payload.nextStock,
        basePrice: _currentProduct.basePrice,
        channelStocks: adjustedChannelStocks,
      );
      _isUpdatingStock = false;
    });
    ref.invalidate(productWarehouseStocksProvider(_currentProduct.id));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t(
            movementError == null
                ? 'Stok güncellendi'
                : 'Stok güncellendi, hareket kaydı yazılamadı',
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: movementError == null
            ? AppColors.secondary
            : AppColors.statusNew,
      ),
    );
  }

  List<ProductChannelStock> _rebalanceChannelStocks(int delta) {
    if (_currentProduct.channelStocks.isEmpty) return const [];

    final updated = _currentProduct.channelStocks
        .map(
          (stock) => ProductChannelStock(
            channelName: stock.channelName,
            isActive: stock.isActive,
            stock: stock.stock,
            price: stock.price,
          ),
        )
        .toList(growable: false);

    if (delta > 0) {
      final index = updated.indexWhere((stock) => stock.isActive);
      final targetIndex = index >= 0 ? index : 0;
      final target = updated[targetIndex];
      updated[targetIndex] = ProductChannelStock(
        channelName: target.channelName,
        isActive: target.isActive,
        stock: target.stock + delta,
        price: target.price,
      );
      return updated;
    }

    var remaining = delta.abs();
    final sortedIndexes = List<int>.generate(updated.length, (index) => index)
      ..sort((a, b) => updated[b].stock.compareTo(updated[a].stock));

    for (final index in sortedIndexes) {
      if (remaining <= 0) break;

      final current = updated[index];
      final removable = min(current.stock, remaining);

      updated[index] = ProductChannelStock(
        channelName: current.channelName,
        isActive: current.isActive,
        stock: current.stock - removable,
        price: current.price,
      );
      remaining -= removable;
    }

    return updated;
  }

  @override
  Widget build(BuildContext context) {
    final product = _currentProduct;
    final stockColor = _stockColor(product.totalStock);
    final warehouseStocksAsync = ref.watch(
      productWarehouseStocksProvider(product.id),
    );
    final activeChannels = product.channelStocks
        .where((stock) => stock.isActive)
        .toList(growable: false);
    final inactiveChannels = product.channelStocks
        .where((stock) => !stock.isActive)
        .toList(growable: false);
    final inventoryValue = product.basePrice * product.totalStock;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: _DetailBottomActions(
        isUpdatingStock: _isUpdatingStock,
        onHistoryTap: _openStockHistory,
        onUpdateTap: _openStockUpdateSheet,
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
              top: -110,
              right: -60,
              child: _BackgroundOrb(
                size: 240,
                colors: [Color(0x4410B981), Color(0x0010B981)],
              ),
            ),
            const Positioned(
              top: 220,
              left: -80,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x22059669), Color(0x00059669)],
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
                        _DetailTopBar(
                          onBack: () => Navigator.of(context).maybePop(),
                          onEdit: _onEditProduct,
                        ),
                        const SizedBox(height: 20),
                        _ProductHeroCard(
                          product: product,
                          stockColor: stockColor,
                          onCopySku: _copySku,
                        ),
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final tileWidth = (constraints.maxWidth - 12) / 2;
                            return Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    icon: Icons.inventory_2_rounded,
                                    label: 'Toplam stok',
                                    value: '${product.totalStock}',
                                    color: stockColor,
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    icon: Icons.currency_lira_rounded,
                                    label: 'Baz fiyat',
                                    value: _currencyFormat.format(
                                      product.basePrice,
                                    ),
                                    color: const Color(0xFF2563EB),
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    icon: Icons.payments_rounded,
                                    label: 'Envanter değeri',
                                    value: _currencyFormat.format(
                                      inventoryValue,
                                    ),
                                    color: const Color(0xFF0F766E),
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    icon: Icons.storefront_rounded,
                                    label: 'Aktif kanal',
                                    value: '${activeChannels.length}',
                                    color: const Color(0xFF2563EB),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 26),
                        const _SectionHeader(
                          eyebrow: 'ÜRÜN KİMLİĞİ',
                          title: 'Temel bilgiler',
                          subtitle:
                              'Ürünün kimlik ve sınıflandırma alanlarını tek blokta tutuyoruz.',
                        ),
                        const SizedBox(height: 14),
                        _InfoSurface(
                          children: [
                            _InfoTile(
                              icon: Icons.category_rounded,
                              label: 'Kategori',
                              value: product.category ?? 'Belirtilmemiş',
                            ),
                            const Divider(height: 24),
                            _InfoTile(
                              icon: Icons.qr_code_rounded,
                              label: 'SKU',
                              value: product.sku,
                            ),
                            if ((product.barcode ?? '').isNotEmpty) ...[
                              const Divider(height: 24),
                              _InfoTile(
                                icon: Icons.qr_code_scanner_rounded,
                                label: 'Barkod',
                                value: product.barcode!,
                              ),
                            ],
                            const Divider(height: 24),
                            _InfoTile(
                              icon: Icons.tag_rounded,
                              label: 'Ürün ID',
                              value: product.id,
                            ),
                          ],
                        ),
                        const SizedBox(height: 26),
                        _SectionHeader(
                          eyebrow: 'DEPO AĞI',
                          title: 'Depo bazlı stok',
                          subtitle:
                              'Bu ürünün stok, rezerv ve giriş baskısını depo kırılımında izle.',
                          trailing: warehouseStocksAsync.maybeWhen(
                            data: (stocks) => stocks.isEmpty
                                ? null
                                : _CountBadge(
                                    label: '${stocks.length} depo',
                                    color: const Color(0xFF0F766E),
                                  ),
                            orElse: () => null,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _WarehouseInventorySection(
                          warehouseStocksAsync: warehouseStocksAsync,
                        ),
                        const SizedBox(height: 26),
                        _SectionHeader(
                          eyebrow: 'KANAL DAĞILIMI',
                          title: 'Kanal bazlı stok ve fiyat',
                          subtitle:
                              'Her kanalın stok ve fiyat bilgisini ayrı kartta gösteriyoruz.',
                          trailing: _CountBadge(
                            label: '${product.channelStocks.length} kanal',
                            color: const Color(0xFF2563EB),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (product.channelStocks.isEmpty)
                          const _EmptyCard(
                            icon: Icons.storefront_rounded,
                            title: 'Kanal verisi bulunmuyor',
                            message:
                                'Bu ürün için henüz kanal bazlı stok ve fiyat bilgisi eşleşmedi.',
                          )
                        else ...[
                          ...activeChannels.map(
                            (stock) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _ChannelDistributionCard(stock: stock),
                            ),
                          ),
                          if (inactiveChannels.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            const _MiniHeader(
                              title: 'Pasif kanallar',
                              icon: Icons.visibility_off_rounded,
                            ),
                            const SizedBox(height: 10),
                            ...inactiveChannels.map(
                              (stock) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _ChannelDistributionCard(
                                  stock: stock,
                                  isInactive: true,
                                ),
                              ),
                            ),
                          ],
                        ],
                        if (product.totalStock <= 10) ...[
                          const SizedBox(height: 26),
                          _InventoryWarningCard(
                            stock: product.totalStock,
                            color: stockColor,
                          ),
                        ],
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

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.onBack, required this.onEdit});

  final VoidCallback onBack;
  final Future<void> Function() onEdit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _IconSurfaceButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: onBack,
        ),
        const Spacer(),
        _IconSurfaceButton(
          icon: Icons.edit_rounded,
          onTap: () => onEdit(),
          isPrimary: true,
        ),
      ],
    );
  }
}

class _IconSurfaceButton extends StatelessWidget {
  const _IconSurfaceButton({
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;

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
          color: isPrimary ? Colors.transparent : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color:
                (isPrimary ? const Color(0xFF10B981) : const Color(0xFF0F172A))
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
          color: isPrimary ? Colors.white : AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _ProductHeroCard extends StatelessWidget {
  const _ProductHeroCard({
    required this.product,
    required this.stockColor,
    required this.onCopySku,
  });

  final Product product;
  final Color stockColor;
  final Future<void> Function() onCopySku;

  @override
  Widget build(BuildContext context) {
    final inventoryValue = product.basePrice * product.totalStock;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF052E2B), Color(0xFF0F766E), Color(0xFF10B981)],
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
      child: Stack(
        children: [
          Positioned(
            top: -28,
            right: -10,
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
            children: [
              _ArtworkCard(product: product),
              const SizedBox(height: 18),
              Text(
                product.name,
                textAlign: TextAlign.center,
                style: AppTextStyles.heading2.copyWith(
                  color: Colors.white,
                  fontSize: 30,
                  height: 1.08,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: OutlinedButton.icon(
                      onPressed: () => onCopySku(),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: Text(
                        AppStrings.t('SKU: ${product.sku}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  _HeroTag(
                    text: product.category ?? 'Kategori yok',
                    icon: Icons.category_rounded,
                  ),
                  _HeroTag(
                    text: _stockLabel(product.totalStock),
                    icon: Icons.inventory_2_rounded,
                    color: stockColor,
                  ),
                  _HeroTag(
                    text: NumberFormat.currency(
                      locale: 'tr_TR',
                      symbol: '₺',
                      decimalDigits: 0,
                    ).format(inventoryValue),
                    icon: Icons.paid_rounded,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ArtworkCard extends StatelessWidget {
  const _ArtworkCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      height: 170,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.12),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: (product.imageUrl ?? '').trim().isNotEmpty
            ? Image.network(
                product.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    _ArtworkFallback(product: product),
              )
            : _ArtworkFallback(product: product),
      ),
    );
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorA, colorB],
        ),
      ),
      child: Center(
        child: Text(
          product.name.isNotEmpty ? product.name[0].toUpperCase() : 'U',
          style: const TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.text, required this.icon, this.color});

  final String text;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Colors.white;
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
          Icon(icon, size: 14, color: resolvedColor),
          const SizedBox(width: 6),
          Text(
            text,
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.14)),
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
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.heading3.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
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
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.label, required this.color});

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
        AppStrings.t(label),
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoSurface extends StatelessWidget {
  const _InfoSurface({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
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
      child: Column(children: children),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t(label),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTextStyles.subtitle.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniHeader extends StatelessWidget {
  const _MiniHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          AppStrings.t(title),
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: AppColors.secondary, size: 30),
          ),
          const SizedBox(height: 16),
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

class _WarehouseInventorySection extends StatelessWidget {
  const _WarehouseInventorySection({required this.warehouseStocksAsync});

  final AsyncValue<List<ProductWarehouseStock>> warehouseStocksAsync;

  @override
  Widget build(BuildContext context) {
    return warehouseStocksAsync.when(
      data: (stocks) {
        if (stocks.isEmpty) {
          return const _EmptyCard(
            icon: Icons.warehouse_outlined,
            title: 'Depo bazlı kayıt yok',
            message: 'Bu ürün için henüz depo bakiyesi görünmüyor.',
          );
        }

        return Column(
          children: stocks
              .map(
                (stock) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _WarehouseStockCard(stock: stock),
                ),
              )
              .toList(growable: false),
        );
      },
      loading: () => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      ),
      error: (error, _) => _EmptyCard(
        icon: Icons.inventory_2_outlined,
        title: 'Depo stokları alınamadı',
        message: AppStrings.t(error.toString()),
      ),
    );
  }
}

class _WarehouseStockCard extends StatelessWidget {
  const _WarehouseStockCard({required this.stock});

  final ProductWarehouseStock stock;

  @override
  Widget build(BuildContext context) {
    final tone = stock.isLowStock
        ? AppColors.statusNew
        : const Color(0xFF0F766E);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: tone.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: tone.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(Icons.warehouse_rounded, color: tone, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          stock.warehouseName,
                          style: AppTextStyles.subtitle.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (stock.isDefault)
                          const _CountBadge(
                            label: 'Varsayılan',
                            color: Color(0xFF0F766E),
                          ),
                        _CountBadge(
                          label: stock.isActive ? 'Aktif' : 'Pasif',
                          color: stock.isActive
                              ? AppColors.secondary
                              : AppColors.textSecondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stock.warehouseCode} · ${stock.city}',
                      style: AppTextStyles.bodySecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetricPill(
                icon: Icons.inventory_2_rounded,
                label: AppStrings.t('Stok: ${stock.onHand}'),
                color: tone,
              ),
              _MetricPill(
                icon: Icons.check_circle_rounded,
                label:
                    '${stock.available} ${AppStrings.t('Kullanılabilir').toLowerCase()}',
                color: const Color(0xFF0F766E),
              ),
              _MetricPill(
                icon: Icons.lock_clock_rounded,
                label:
                    '${stock.reserved} ${AppStrings.t('Rezerve').toLowerCase()}',
                color: const Color(0xFF2563EB),
              ),
              _MetricPill(
                icon: Icons.south_west_rounded,
                label:
                    '${stock.inbound} ${AppStrings.t('Giriş').toLowerCase()}',
                color: const Color(0xFF7C3AED),
              ),
            ],
          ),
          if (stock.reorderPoint > 0 || stock.lastCountedAt != null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (stock.reorderPoint > 0)
                  _StatusChip(
                    label: stock.isLowStock
                        ? 'Yeniden sipariş eşiğinde'
                        : 'Eşik: ${stock.reorderPoint}',
                    color: stock.isLowStock
                        ? AppColors.statusNew
                        : const Color(0xFF0F766E),
                  ),
                if (stock.lastCountedAt != null)
                  _StatusChip(
                    label:
                        'Son sayım ${DateFormat('d MMM', AppStrings.dateLocale).format(stock.lastCountedAt!)}',
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ],
          if (stock.bins.isNotEmpty) ...[
            const SizedBox(height: 16),
            const _MiniHeader(
              title: 'Lokasyonlar',
              icon: Icons.grid_view_rounded,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: stock.bins
                  .map(
                    (bin) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bin.code,
                            style: AppTextStyles.small.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppStrings.t('${bin.available} adet'),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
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

class _ChannelDistributionCard extends StatelessWidget {
  const _ChannelDistributionCard({
    required this.stock,
    this.isInactive = false,
  });

  final ProductChannelStock stock;
  final bool isInactive;

  @override
  Widget build(BuildContext context) {
    final channelColor = _channelColor(stock.channelName);
    final stockColor = _stockColor(stock.stock);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isInactive
            ? const Color(0xFFF8FAFC)
            : Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isInactive
              ? AppColors.border
              : channelColor.withValues(alpha: 0.14),
        ),
        boxShadow: isInactive
            ? null
            : [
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
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: isInactive
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        channelColor.withValues(alpha: 0.95),
                        channelColor.withValues(alpha: 0.72),
                      ],
                    ),
              color: isInactive ? Colors.white : null,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isInactive
                    ? AppColors.border
                    : channelColor.withValues(alpha: 0.16),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              stock.channelName.isNotEmpty
                  ? stock.channelName[0].toUpperCase()
                  : 'K',
              style: TextStyle(
                color: isInactive ? AppColors.textSecondary : Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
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
                        stock.channelName,
                        style: AppTextStyles.subtitle.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: isInactive
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _StatusChip(
                      label: stock.isActive ? 'Aktif' : 'Pasif',
                      color: stock.isActive
                          ? AppColors.secondary
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MetricPill(
                      icon: Icons.inventory_2_rounded,
                      label: '${stock.stock} adet',
                      color: stockColor,
                    ),
                    _MetricPill(
                      icon: Icons.currency_lira_rounded,
                      label: NumberFormat.currency(
                        locale: 'tr_TR',
                        symbol: '₺',
                        decimalDigits: 0,
                      ).format(stock.price),
                      color: channelColor,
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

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

class _MetricPill extends StatelessWidget {
  const _MetricPill({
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
            AppStrings.t(label),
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

class _InventoryWarningCard extends StatelessWidget {
  const _InventoryWarningCard({required this.stock, required this.color});

  final int stock;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isOut = stock == 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              isOut
                  ? Icons.remove_shopping_cart_rounded
                  : Icons.warning_rounded,
              color: color,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOut ? 'Stok tükendi' : 'Düşük stok uyarısı',
                  style: AppTextStyles.subtitle.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isOut
                      ? 'Bu ürün için yeni stok girişi yapmadan satış baskısı yönetilemez.'
                      : 'Bu ürünün stoğu $stock adede düştü. Yeni tedarik veya iç transfer planlanmalı.',
                  style: AppTextStyles.caption.copyWith(
                    color: color.withValues(alpha: 0.92),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailBottomActions extends StatelessWidget {
  const _DetailBottomActions({
    required this.isUpdatingStock,
    required this.onHistoryTap,
    required this.onUpdateTap,
  });

  final bool isUpdatingStock;
  final Future<void> Function() onHistoryTap;
  final Future<void> Function() onUpdateTap;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => onHistoryTap(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  icon: const Icon(Icons.history_rounded),
                  label: Text(AppStrings.t('Stok hareketleri')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0F766E), Color(0xFF10B981)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.26),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    height: 58,
                    child: ElevatedButton.icon(
                      onPressed: isUpdatingStock ? null : () => onUpdateTap(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      icon: isUpdatingStock
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.add_box_rounded),
                      label: Text(
                        AppStrings.t(
                          isUpdatingStock ? 'Kaydediliyor...' : 'Stok güncelle',
                        ),
                        style: AppTextStyles.subtitle.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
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

enum _StockUpdateMode { increase, decrease, setValue }

class _StockUpdatePayload {
  const _StockUpdatePayload({
    required this.mode,
    required this.inputValue,
    required this.delta,
    required this.nextStock,
    required this.source,
    this.note,
  });

  final _StockUpdateMode mode;
  final int inputValue;
  final int delta;
  final int nextStock;
  final String source;
  final String? note;
}

class _StockUpdateSheet extends StatefulWidget {
  const _StockUpdateSheet({
    required this.productName,
    required this.currentStock,
  });

  final String productName;
  final int currentStock;

  @override
  State<_StockUpdateSheet> createState() => _StockUpdateSheetState();
}

class _StockUpdateSheetState extends State<_StockUpdateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _valueCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController(
    text: AppStrings.t('Manuel stok güncelleme'),
  );
  final _noteCtrl = TextEditingController();

  _StockUpdateMode _mode = _StockUpdateMode.increase;

  @override
  void dispose() {
    _valueCtrl.dispose();
    _sourceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  int get _inputValue => int.tryParse(_valueCtrl.text.trim()) ?? 0;

  int get _delta {
    switch (_mode) {
      case _StockUpdateMode.increase:
        return _inputValue;
      case _StockUpdateMode.decrease:
        return -_inputValue;
      case _StockUpdateMode.setValue:
        return _inputValue - widget.currentStock;
    }
  }

  int get _nextStock => max(0, widget.currentStock + _delta);

  String get _valueLabel {
    switch (_mode) {
      case _StockUpdateMode.increase:
        return AppStrings.t('Eklenecek adet');
      case _StockUpdateMode.decrease:
        return AppStrings.t('Düşülecek adet');
      case _StockUpdateMode.setValue:
        return AppStrings.t('Yeni stok değeri');
    }
  }

  String get _helperText {
    switch (_mode) {
      case _StockUpdateMode.increase:
        return AppStrings.t(
          'Tedarik, iade girişi veya iç transfer için kullan.',
        );
      case _StockUpdateMode.decrease:
        return AppStrings.t('Kayıp, hasar veya manuel düşüm için kullan.');
      case _StockUpdateMode.setValue:
        return AppStrings.t(
          'Sayım sonrası stoğu doğrudan doğru değere sabitle.',
        );
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_delta == 0) return;

    Navigator.of(context).pop(
      _StockUpdatePayload(
        mode: _mode,
        inputValue: _inputValue,
        delta: _delta,
        nextStock: _nextStock,
        source: _sourceCtrl.text.trim(),
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final previewColor = _stockColor(_nextStock);

    return Container(
      decoration: const BoxDecoration(color: Colors.transparent),
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: Container(
                              width: 42,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            splashRadius: 18,
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      AppStrings.t('Stok güncelle'),
                      style: AppTextStyles.heading3.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.productName,
                      style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = (constraints.maxWidth - 12) / 2;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: width,
                              child: _MetricCard(
                                icon: Icons.inventory_2_rounded,
                                label: 'Mevcut stok',
                                value: '${widget.currentStock}',
                                color: _stockColor(widget.currentStock),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: _MetricCard(
                                icon: Icons.sync_alt_rounded,
                                label: 'Yeni stok',
                                value: '$_nextStock',
                                color: previewColor,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    _FormSurface(
                      title: 'Güncelleme tipi',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _ModeChip(
                            label: 'Stok ekle',
                            color: AppColors.secondary,
                            isSelected: _mode == _StockUpdateMode.increase,
                            onTap: () => setState(
                              () => _mode = _StockUpdateMode.increase,
                            ),
                          ),
                          _ModeChip(
                            label: 'Stok düş',
                            color: AppColors.statusNew,
                            isSelected: _mode == _StockUpdateMode.decrease,
                            onTap: () => setState(
                              () => _mode = _StockUpdateMode.decrease,
                            ),
                          ),
                          _ModeChip(
                            label: 'Sabit sayıya çek',
                            color: AppColors.primary,
                            isSelected: _mode == _StockUpdateMode.setValue,
                            onTap: () => setState(
                              () => _mode = _StockUpdateMode.setValue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _FormSurface(
                      title: 'Detaylar',
                      subtitle: _helperText,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _valueCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: _valueLabel,
                              hintText: AppStrings.t('0'),
                              prefixIcon: const Icon(Icons.inventory_2_rounded),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: AppColors.secondary,
                                  width: 1.4,
                                ),
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (value) {
                              final parsed = int.tryParse((value ?? '').trim());
                              if (parsed == null || parsed < 0) {
                                return AppStrings.t('Geçerli bir sayı gir');
                              }
                              if (_mode != _StockUpdateMode.setValue &&
                                  parsed == 0) {
                                return AppStrings.t('0 dışında bir değer gir');
                              }
                              if (_mode == _StockUpdateMode.decrease &&
                                  parsed > widget.currentStock) {
                                return AppStrings.t(
                                  'Mevcut stoktan fazla düşemezsin',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _sourceCtrl,
                            decoration: InputDecoration(
                              labelText: AppStrings.t('Kaynak'),
                              hintText: AppStrings.t('Örn: Sayım düzeltmesi'),
                              prefixIcon: const Icon(Icons.edit_note_rounded),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: AppColors.secondary,
                                  width: 1.4,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return AppStrings.t('Kaynak zorunlu');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _noteCtrl,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: AppStrings.t('Not (opsiyonel)'),
                              hintText: AppStrings.t(
                                'İşlemin nedenini veya ek bilgiyi yaz',
                              ),
                              alignLabelWithHint: true,
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(bottom: 48),
                                child: Icon(Icons.notes_rounded),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: previewColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: previewColor.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.radar_rounded,
                              color: previewColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.t('Yeni stok görünümü'),
                                  style: AppTextStyles.subtitle.copyWith(
                                    color: previewColor,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  AppStrings.t(
                                    'Değişim: ${_delta > 0 ? '+' : ''}$_delta adet, yeni stok: $_nextStock',
                                  ),
                                  style: AppTextStyles.caption.copyWith(
                                    color: previewColor.withValues(alpha: 0.92),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 18,
                            ),
                            label: Text(
                              AppStrings.t('Vazgeç'),
                              style: AppTextStyles.subtitle.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF0F766E), Color(0xFF10B981)],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF10B981,
                                  ).withValues(alpha: 0.22),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                              icon: const Icon(Icons.save_rounded),
                              label: Text(
                                AppStrings.t('Stok değişikliğini uygula'),
                                style: AppTextStyles.subtitle.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormSurface extends StatelessWidget {
  const _FormSurface({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(title),
            style: AppTextStyles.subtitle.copyWith(fontSize: 18),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              AppStrings.t(subtitle!),
              style: AppTextStyles.caption.copyWith(height: 1.45),
            ),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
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

Color _channelColor(String channelName) {
  final normalized = channelName.toLowerCase();

  if (normalized.contains('trendyol')) return AppColors.channelTrendyol;
  if (normalized.contains('hepsiburada')) return AppColors.channelHepsiburada;
  if (normalized.contains('amazon')) return AppColors.channelAmazon;
  if (normalized.contains('n11')) return AppColors.channelN11;

  return AppColors.primary;
}
