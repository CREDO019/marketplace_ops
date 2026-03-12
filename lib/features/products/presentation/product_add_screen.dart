import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/products/application/products_controller.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product_warehouse_seed.dart';
import 'package:marketplace_ops/features/warehouse/application/warehouse_network_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/warehouse_overview.dart';
import 'package:marketplace_ops/features/warehouse/presentation/warehouse_create_sheet.dart';
import 'package:marketplace_ops/shared/widgets/barcode_scanner_screen.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class ProductAddScreen extends ConsumerStatefulWidget {
  const ProductAddScreen({super.key, this.initialProduct});

  final Product? initialProduct;

  bool get isEdit => initialProduct != null;

  @override
  ConsumerState<ProductAddScreen> createState() => _ProductAddScreenState();
}

class _ProductAddScreenState extends ConsumerState<ProductAddScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '0');
  final _stockCtrl = TextEditingController(text: '0');
  final _categoryCtrl = TextEditingController();
  final _imageUrlCtrl = TextEditingController();
  final Map<String, TextEditingController> _warehouseQtyCtrls = {};
  final Set<String> _selectedWarehouseIds = <String>{};

  bool _isSaving = false;
  bool _isCreatingWarehouse = false;

  static const _categories = [
    'Elektronik',
    'Ev & Yaşam',
    'Moda',
    'Kozmetik',
    'Spor',
    'Anne & Bebek',
  ];

  final _currency = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialProduct != null) {
      final p = widget.initialProduct!;
      _nameCtrl.text = p.name;
      _skuCtrl.text = p.sku;
      _barcodeCtrl.text = p.barcode ?? '';
      _priceCtrl.text = p.basePrice.toStringAsFixed(2);
      _stockCtrl.text = p.totalStock.toString();
      _categoryCtrl.text = p.category ?? '';
      _imageUrlCtrl.text = p.imageUrl ?? '';
    }

    _nameCtrl.addListener(_onPreviewChanged);
    _skuCtrl.addListener(_onPreviewChanged);
    _barcodeCtrl.addListener(_onPreviewChanged);
    _priceCtrl.addListener(_onPreviewChanged);
    _stockCtrl.addListener(_onPreviewChanged);
    _categoryCtrl.addListener(_onPreviewChanged);

    if (!widget.isEdit) {
      Future.microtask(
        () => ref.read(warehouseNetworkControllerProvider.notifier).load(),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_onPreviewChanged);
    _skuCtrl.removeListener(_onPreviewChanged);
    _barcodeCtrl.removeListener(_onPreviewChanged);
    _priceCtrl.removeListener(_onPreviewChanged);
    _stockCtrl.removeListener(_onPreviewChanged);
    _categoryCtrl.removeListener(_onPreviewChanged);

    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _barcodeCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _categoryCtrl.dispose();
    _imageUrlCtrl.dispose();
    for (final controller in _warehouseQtyCtrls.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onPreviewChanged() {
    if (mounted) setState(() {});
  }

  double get _price =>
      double.tryParse(_priceCtrl.text.trim().replaceAll(',', '.')) ?? 0;

  int get _stock => int.tryParse(_stockCtrl.text.trim()) ?? 0;

  bool get _hasWarehouseAssignments => _selectedWarehouseIds.isNotEmpty;

  int get _allocatedStock => _selectedWarehouseIds.fold<int>(
    0,
    (sum, warehouseId) =>
        sum +
        (int.tryParse(_warehouseQtyCtrls[warehouseId]?.text.trim() ?? '0') ??
            0),
  );

  Color get _stockColor {
    if (_stock <= 0) return AppColors.statusCancelled;
    if (_stock <= 10) return AppColors.statusNew;
    return AppColors.secondary;
  }

  String get _stockLabel {
    if (_stock <= 0) return AppStrings.t('Stok yok');
    if (_stock <= 10) return AppStrings.t('Kritik stok');
    return AppStrings.t('Stok normal');
  }

  Future<void> _scanBarcode() async {
    final scannedCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => BarcodeScannerScreen(
          title: AppStrings.t('Ürün barkodunu tara'),
          subtitle: AppStrings.t(
            'Ürün paketindeki barkodu okut. Okunan değer barkod alanına otomatik yazılacak.',
          ),
        ),
      ),
    );
    if (!mounted || scannedCode == null) return;

    final normalized = scannedCode.trim();
    if (normalized.isEmpty) return;

    _barcodeCtrl.text = normalized;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('Barkod alana işlendi: $normalized')),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  TextEditingController _warehouseQtyControllerFor(
    String warehouseId, {
    int initialQuantity = 0,
  }) {
    return _warehouseQtyCtrls.putIfAbsent(
      warehouseId,
      () => TextEditingController(text: '$initialQuantity'),
    );
  }

  void _toggleWarehouseSelection(String warehouseId, {required bool selected}) {
    setState(() {
      if (selected) {
        final initialQuantity = _selectedWarehouseIds.isEmpty ? _stock : 0;
        _selectedWarehouseIds.add(warehouseId);
        _warehouseQtyControllerFor(
          warehouseId,
          initialQuantity: initialQuantity,
        );
      } else {
        _selectedWarehouseIds.remove(warehouseId);
      }
    });

    _syncStockFromWarehouseAssignments();
  }

  void _syncStockFromWarehouseAssignments() {
    if (widget.isEdit || !_hasWarehouseAssignments) return;

    final nextValue = '$_allocatedStock';
    if (_stockCtrl.text == nextValue) return;

    _stockCtrl.text = nextValue;
    _stockCtrl.selection = TextSelection.collapsed(
      offset: _stockCtrl.text.length,
    );
  }

  String? _validateWarehouseAssignments() {
    if (!_hasWarehouseAssignments) return null;

    for (final warehouseId in _selectedWarehouseIds) {
      final quantity = int.tryParse(
        _warehouseQtyCtrls[warehouseId]?.text.trim() ?? '',
      );
      if (quantity == null || quantity < 0) {
        return AppStrings.t(
          'Seçili her depo için 0 veya daha büyük bir adet gir.',
        );
      }
    }

    return null;
  }

  List<ProductWarehouseSeed> _buildWarehouseSeeds() {
    return _selectedWarehouseIds
        .map(
          (warehouseId) => ProductWarehouseSeed(
            warehouseId: warehouseId,
            quantity:
                int.tryParse(
                  _warehouseQtyCtrls[warehouseId]?.text.trim() ?? '0',
                ) ??
                0,
          ),
        )
        .toList(growable: false);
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
      final state = ref.read(warehouseNetworkControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            state.errorMessage ?? AppStrings.t('Depo kaydedilemedi'),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      return;
    }

    _toggleWarehouseSelection(created.id, selected: true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t(
            '${created.name} deposu hazır. Ürüne stok atayabilirsin.',
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final warehouseError = _validateWarehouseAssignments();
    if (warehouseError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(warehouseError),
          backgroundColor: AppColors.statusCancelled,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _isSaving = true);

    final controller = ref.read(productsControllerProvider.notifier);
    final ok = widget.isEdit
        ? await controller.updateProduct(
            id: widget.initialProduct!.id,
            name: _nameCtrl.text.trim(),
            sku: _skuCtrl.text.trim(),
            price: _price,
            stock: _stock,
            barcode: _barcodeCtrl.text.trim().isEmpty
                ? null
                : _barcodeCtrl.text.trim(),
            category: _categoryCtrl.text.trim().isEmpty
                ? null
                : _categoryCtrl.text.trim(),
            imageUrl: _imageUrlCtrl.text.trim().isEmpty
                ? null
                : _imageUrlCtrl.text.trim(),
          )
        : await controller.addProduct(
            name: _nameCtrl.text.trim(),
            sku: _skuCtrl.text.trim(),
            price: _price,
            stock: _stock,
            warehouseSeeds: _hasWarehouseAssignments
                ? _buildWarehouseSeeds()
                : null,
            barcode: _barcodeCtrl.text.trim().isEmpty
                ? null
                : _barcodeCtrl.text.trim(),
            category: _categoryCtrl.text.trim().isEmpty
                ? null
                : _categoryCtrl.text.trim(),
            imageUrl: _imageUrlCtrl.text.trim().isEmpty
                ? null
                : _imageUrlCtrl.text.trim(),
          );

    if (!mounted) return;

    setState(() => _isSaving = false);
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      final state = ref.read(productsControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            state.errorMessage ??
                (widget.isEdit ? 'Ürün güncellenemedi' : 'Ürün eklenemedi'),
          ),
          backgroundColor: AppColors.statusCancelled,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageProducts)) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: AccessDeniedState(
          title: AppStrings.t('Ürün yönetimi kapalı'),
          description: AppPermission.manageProducts.deniedDescription,
        ),
      );
    }

    final warehouseState = ref.watch(warehouseNetworkControllerProvider);
    final activeWarehouses = warehouseState.warehouses
        .where((warehouse) => warehouse.isActive)
        .toList(growable: false);
    final name = _nameCtrl.text.trim().isEmpty ? 'Yeni Ürün' : _nameCtrl.text;
    final sku = _skuCtrl.text.trim().isEmpty ? 'SKU-XXXX' : _skuCtrl.text;
    final barcode = _barcodeCtrl.text.trim();
    final category = _categoryCtrl.text.trim().isEmpty
        ? 'Kategori seçilmedi'
        : _categoryCtrl.text.trim();
    final totalValue = _price * _stock;
    final title = widget.isEdit ? 'Ürün Düzenle' : 'Ürün Ekle';
    final subtitle = widget.isEdit
        ? 'Ürün bilgilerini güncelle, stok ve fiyatı anlık iyileştir.'
        : 'Ürün bilgilerini doldur, stok ve fiyatı tek ekranda yönet.';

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
        child: Form(
          key: _formKey,
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 236,
                pinned: true,
                elevation: 0,
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                leading: IconButton(
                  icon: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: const Icon(Icons.arrow_back_rounded),
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.pin,
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF052E2B),
                          Color(0xFF0F766E),
                          Color(0xFF10B981),
                        ],
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.xl,
                          AppSpacing.xl,
                          AppSpacing.xxl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Icon(
                                widget.isEdit
                                    ? Icons.edit_note_rounded
                                    : Icons.add_box_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              AppStrings.t(title),
                              style: AppTextStyles.heading1.copyWith(
                                color: Colors.white,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              AppStrings.t(subtitle),
                              style: AppTextStyles.body.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildPreviewCard(
                      name: name,
                      sku: sku,
                      barcode: barcode,
                      category: category,
                      totalValue: totalValue,
                      warehouseCount: _selectedWarehouseIds.length,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildSectionCard(
                      title: 'Temel Bilgiler',
                      icon: Icons.info_rounded,
                      color: AppColors.primary,
                      child: Column(
                        children: [
                          _buildInputField(
                            controller: _nameCtrl,
                            label: 'Ürün Adı',
                            hint: 'Örn: Bluetooth Kulaklık',
                            icon: Icons.inventory_2_rounded,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Zorunlu'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildInputField(
                            controller: _skuCtrl,
                            label: 'SKU',
                            hint: 'Örn: BLT-9001',
                            icon: Icons.qr_code_rounded,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Zorunlu'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildInputField(
                            controller: _barcodeCtrl,
                            label: 'Barkod (opsiyonel)',
                            hint: 'Örn: 8691234567890',
                            icon: Icons.qr_code_scanner_rounded,
                            validator: (_) => null,
                            keyboardType: TextInputType.number,
                            suffixIcon: IconButton(
                              tooltip: AppStrings.t('Kamerayla tara'),
                              onPressed: _scanBarcode,
                              icon: const Icon(Icons.photo_camera_back_rounded),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildInputField(
                            controller: _categoryCtrl,
                            label: 'Kategori (opsiyonel)',
                            hint: 'Örn: Elektronik',
                            icon: Icons.category_rounded,
                            validator: (_) => null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              AppStrings.t('Hızlı kategori seçimi'),
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: _categories
                                .map((c) => _buildCategoryChip(c))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildSectionCard(
                      title: 'Fiyat ve Stok',
                      icon: Icons.paid_rounded,
                      color: AppColors.secondary,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildInputField(
                                  controller: _priceCtrl,
                                  label: 'Fiyat',
                                  hint: '0.00',
                                  icon: Icons.currency_lira_rounded,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  validator: (v) {
                                    final parsed =
                                        double.tryParse(
                                          (v ?? '').replaceAll(',', '.'),
                                        ) ??
                                        -1;
                                    return parsed >= 0
                                        ? null
                                        : 'Geçerli fiyat girin';
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _buildInputField(
                                  controller: _stockCtrl,
                                  label: 'Stok',
                                  hint: '0',
                                  icon: Icons.warehouse_rounded,
                                  enabled: !_hasWarehouseAssignments,
                                  keyboardType: TextInputType.number,
                                  validator: (v) {
                                    final parsed = int.tryParse(v ?? '') ?? -1;
                                    return parsed >= 0
                                        ? null
                                        : 'Geçerli stok girin';
                                  },
                                ),
                              ),
                            ],
                          ),
                          if (_hasWarehouseAssignments) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              AppStrings.t(
                                'Toplam stok seçili depolardaki adetlerin toplamından otomatik hesaplanır.',
                              ),
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          AnimatedContainer(
                            duration: AppDurations.normal,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: _stockColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: _stockColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.sm),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                  child: Icon(
                                    _stock <= 0
                                        ? Icons.remove_shopping_cart_rounded
                                        : (_stock <= 10
                                              ? Icons.warning_rounded
                                              : Icons.check_circle_rounded),
                                    color: _stockColor,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _stockLabel,
                                        style: AppTextStyles.subtitle.copyWith(
                                          color: _stockColor,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        AppStrings.t(
                                          'Toplam stok değeri: ${_currency.format(totalValue)}',
                                        ),
                                        style: AppTextStyles.caption,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.isEdit) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _buildSectionCard(
                        title: 'Depo Aktivasyonu',
                        icon: Icons.account_tree_rounded,
                        color: const Color(0xFF0F766E),
                        child: _buildWarehouseAssignmentSection(
                          state: warehouseState,
                          warehouses: activeWarehouses,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    _buildSectionCard(
                      title: 'Opsiyonel Bilgiler',
                      icon: Icons.image_rounded,
                      color: AppColors.statusShipping,
                      child: _buildInputField(
                        controller: _imageUrlCtrl,
                        label: 'Görsel URL (opsiyonel)',
                        hint: 'https://.../urun.jpg',
                        icon: Icons.link_rounded,
                        keyboardType: TextInputType.url,
                        validator: (_) => null,
                      ),
                    ),
                    const SizedBox(height: 110),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppGradients.secondary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: AppShadows.gradient(AppColors.secondary),
            ),
            child: SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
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
                    : const Icon(Icons.save_rounded),
                label: Text(
                  _isSaving
                      ? 'Kaydediliyor...'
                      : (widget.isEdit
                            ? 'Değişiklikleri Kaydet'
                            : 'Ürünü Kaydet'),
                  style: AppTextStyles.subtitle.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWarehouseAssignmentSection({
    required WarehouseNetworkState state,
    required List<WarehouseOverview> warehouses,
  }) {
    if (state.isLoading && warehouses.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null && warehouses.isEmpty) {
      return _buildWarehouseStateCard(
        icon: Icons.error_outline_rounded,
        title: 'Depolar alınamadı',
        message: state.errorMessage!,
        color: AppColors.statusCancelled,
        actionLabel: 'Tekrar dene',
        onAction: () =>
            ref.read(warehouseNetworkControllerProvider.notifier).load(),
      );
    }

    if (warehouses.isEmpty) {
      return _buildWarehouseStateCard(
        icon: Icons.warehouse_outlined,
        title: 'Henüz aktif depo yok',
        message:
            'Yönetici önce depo oluşturduğunda ürünü depo bazında aktif hale getirebilirsin.',
        color: const Color(0xFF0F766E),
        actionLabel: _isCreatingWarehouse ? 'Oluşturuluyor...' : 'Depo ekle',
        onAction: _isCreatingWarehouse ? null : _createWarehouse,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.t(
                  'Ürünün hangi depolarda aktif olduğunu ve başlangıç adetini seç.',
                ),
                style: AppTextStyles.bodySecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            TextButton.icon(
              onPressed: _isCreatingWarehouse ? null : _createWarehouse,
              icon: const Icon(Icons.add_home_work_rounded),
              label: Text(
                AppStrings.t(
                  _isCreatingWarehouse ? 'Ekleniyor...' : 'Depo ekle',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: const Color(0xFF0F766E).withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: const Color(0xFF0F766E).withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.t(
                    '${_selectedWarehouseIds.length} depo seçildi · $_allocatedStock adet atanmış',
                  ),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => ref
                    .read(warehouseNetworkControllerProvider.notifier)
                    .load(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(AppStrings.t('Yenile')),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ...warehouses.map((warehouse) {
          final isSelected = _selectedWarehouseIds.contains(warehouse.id);
          final qtyController = _warehouseQtyControllerFor(warehouse.id);
          final accent = isSelected
              ? const Color(0xFF0F766E)
              : AppColors.textSecondary;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: AnimatedContainer(
              duration: AppDurations.normal,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: isSelected
                    ? accent.withValues(alpha: 0.06)
                    : AppColors.background,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: isSelected
                      ? accent.withValues(alpha: 0.22)
                      : AppColors.border,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.warehouse_rounded,
                          color: accent,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  warehouse.name,
                                  style: AppTextStyles.subtitle.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (warehouse.isDefault)
                                  _buildTinyBadge(
                                    label: 'Varsayılan',
                                    color: const Color(0xFF0F766E),
                                  ),
                                _buildTinyBadge(
                                  label: '${warehouse.binCount} lokasyon',
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppStrings.t(
                                '${warehouse.code} · ${warehouse.city.isEmpty ? warehouse.country : warehouse.city}',
                              ),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: isSelected,
                        activeThumbColor: Colors.white,
                        activeTrackColor: accent,
                        onChanged: (value) => _toggleWarehouseSelection(
                          warehouse.id,
                          selected: value,
                        ),
                      ),
                    ],
                  ),
                  if (isSelected) ...[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _buildInputField(
                            controller: qtyController,
                            label: 'Bu depodaki adet',
                            hint: '0',
                            icon: Icons.inventory_2_rounded,
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              final parsed = int.tryParse(value ?? '');
                              return parsed != null && parsed >= 0
                                  ? null
                                  : 'Geçerli adet girin';
                            },
                            onChanged: (_) =>
                                _syncStockFromWarehouseAssignments(),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.t('İlk lokasyon'),
                                style: AppTextStyles.caption,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                warehouse.bins.isEmpty
                                    ? AppStrings.t('Otomatik atanacak')
                                    : warehouse.bins.first.code,
                                style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildWarehouseStateCard({
    required IconData icon,
    required String title,
    required String message,
    required Color color,
    required String actionLabel,
    required VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppStrings.t(title),
            style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(AppStrings.t(message), style: AppTextStyles.bodySecondary),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add_business_rounded),
            label: Text(AppStrings.t(actionLabel)),
          ),
        ],
      ),
    );
  }

  Widget _buildTinyBadge({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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

  Widget _buildPreviewCard({
    required String name,
    required String sku,
    required String barcode,
    required String category,
    required double totalValue,
    required int warehouseCount,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.12)),
        boxShadow: AppShadows.card(AppColors.secondary),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF052E2B),
                  Color(0xFF0F766E),
                  Color(0xFF10B981),
                ],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Center(
                    child: Text(
                      name.characters.first.toUpperCase(),
                      style: AppTextStyles.heading3.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: AppTextStyles.heading3.copyWith(
                          color: Colors.white,
                          fontSize: 20,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        sku,
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      if (barcode.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          barcode,
                          style: AppTextStyles.caption.copyWith(
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      child: Text(
                        category,
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (warehouseCount > 0) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                        ),
                        child: Text(
                          AppStrings.t('$warehouseCount depo aktif'),
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0369A1),
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: _stockColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      child: Text(
                        AppStrings.t('Stok: $_stock'),
                        style: AppTextStyles.caption.copyWith(
                          color: _stockColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _PreviewMetric(
                        label: 'Birim fiyat',
                        value: _currency.format(_price),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _PreviewMetric(
                        label: 'Toplam değer',
                        value: _currency.format(totalValue),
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
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.card(color),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(AppStrings.t(title), style: AppTextStyles.subtitle),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    bool enabled = true,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      enabled: enabled,
      onChanged: onChanged,
      style: AppTextStyles.body,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: AppTextStyles.caption,
        labelStyle: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        prefixIcon: Icon(icon, color: AppColors.textSecondary),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.secondary, width: 1.8),
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String category) {
    final selected =
        _categoryCtrl.text.trim().toLowerCase() == category.toLowerCase();

    return ChoiceChip(
      label: Text(category),
      selected: selected,
      onSelected: (_) {
        _categoryCtrl.text = category;
      },
      selectedColor: AppColors.secondary.withValues(alpha: 0.14),
      side: BorderSide(
        color: selected ? AppColors.secondary : AppColors.border,
      ),
      labelStyle: AppTextStyles.caption.copyWith(
        color: selected ? AppColors.secondary : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    );
  }
}

class _PreviewMetric extends StatelessWidget {
  const _PreviewMetric({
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
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: AppTextStyles.subtitle),
      ],
    );
  }
}
