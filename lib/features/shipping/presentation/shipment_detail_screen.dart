import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/shipping/application/shipping_controller.dart';
import 'package:marketplace_ops/features/shipping/infrastructure/models/shipment.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class ShipmentDetailScreen extends ConsumerStatefulWidget {
  const ShipmentDetailScreen({super.key, required this.shipment});

  final Shipment shipment;

  @override
  ConsumerState<ShipmentDetailScreen> createState() =>
      _ShipmentDetailScreenState();
}

class _ShipmentDetailScreenState extends ConsumerState<ShipmentDetailScreen> {
  DateFormat get _dateFormat =>
      DateFormat('dd MMM yyyy, HH:mm', AppStrings.dateLocale);
  late final TextEditingController _trackingController;

  late Shipment _shipment;
  bool _isUpdating = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _shipment = widget.shipment;
    _trackingController = TextEditingController(
      text: widget.shipment.trackingNumber ?? '',
    );
  }

  @override
  void dispose() {
    _trackingController.dispose();
    super.dispose();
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
      case CargoCompany.ups:
        return const Color(0xFF6D28D9);
      case CargoCompany.dhl:
        return const Color(0xFFD97706);
      case CargoCompany.fedex:
        return const Color(0xFF7C3AED);
      case CargoCompany.trendyolExpress:
        return AppColors.channelTrendyol;
      case CargoCompany.hepsijet:
        return AppColors.channelHepsiburada;
      case CargoCompany.other:
        return AppColors.textSecondary;
    }
  }

  IconData _statusIcon(ShipmentStatus status) {
    switch (status) {
      case ShipmentStatus.pending:
        return Icons.schedule_rounded;
      case ShipmentStatus.labelCreated:
        return Icons.qr_code_rounded;
      case ShipmentStatus.pickedUp:
        return Icons.inventory_2_rounded;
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

  Shipment? _findCurrentShipmentFromState() {
    for (final shipment in ref.read(shippingControllerProvider).shipments) {
      if (shipment.id == _shipment.id) return shipment;
    }
    return null;
  }

  Future<void> _copyTracking() async {
    if (_shipment.trackingNumber == null || _shipment.trackingNumber!.isEmpty) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: _shipment.trackingNumber!));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('Takip numarası kopyalandı')),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _updateTrackingNumber() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageShipping)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageShipping,
      );
      return;
    }

    final trackingNumber = _trackingController.text.trim();
    if (trackingNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('Takip numarası gerekli')),
          backgroundColor: AppColors.statusNew,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isUpdating = true);
    final success = await ref
        .read(shippingControllerProvider.notifier)
        .updateTracking(
          shipmentId: _shipment.id,
          trackingNumber: trackingNumber,
        );

    if (!mounted) return;

    if (!success) {
      setState(() => _isUpdating = false);
      final state = ref.read(shippingControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(state.errorMessage ?? 'Takip numarası güncellenemedi'),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      return;
    }

    final nextShipment = _findCurrentShipmentFromState();
    setState(() {
      _shipment =
          nextShipment ?? _shipment.copyWith(trackingNumber: trackingNumber);
      _isUpdating = false;
      _hasChanges = true;
    });

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('Takip numarası güncellendi')),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  Future<void> _updateShipmentStatus(ShipmentStatus status) async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageShipping)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageShipping,
      );
      return;
    }

    if (_isUpdating || status == _shipment.status) return;

    setState(() => _isUpdating = true);
    final success = await ref
        .read(shippingControllerProvider.notifier)
        .updateShipmentStatus(shipmentId: _shipment.id, status: status);

    if (!mounted) return;

    if (!success) {
      setState(() => _isUpdating = false);
      final state = ref.read(shippingControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t(state.errorMessage ?? 'Kargo durumu güncellenemedi'),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      return;
    }

    final nextShipment = _findCurrentShipmentFromState();
    final now = DateTime.now();
    setState(() {
      _shipment =
          nextShipment ??
          _shipment.copyWith(
            status: status,
            shippedAt:
                status == ShipmentStatus.pickedUp ||
                    status == ShipmentStatus.inTransit ||
                    status == ShipmentStatus.delivered
                ? (_shipment.shippedAt ?? now)
                : _shipment.shippedAt,
            deliveredAt: status == ShipmentStatus.delivered
                ? (_shipment.deliveredAt ?? now)
                : _shipment.deliveredAt,
          );
      _isUpdating = false;
      _hasChanges = true;
    });

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('Kargo durumu güncellendi')),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  Future<void> _downloadLabel() async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);
    final url = await ref
        .read(shippingControllerProvider.notifier)
        .downloadLabel(_shipment.id);

    if (!mounted) return;
    setState(() => _isUpdating = false);

    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('Etiket bağlantısı alınamadı')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('Etiket bağlantısı hazır: $url')),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _showTrackingSheet() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageShipping)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageShipping,
      );
      return;
    }

    _trackingController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _trackingController.text.length,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: _ActionSheet(
            title: 'Takip numarası',
            subtitle: 'Taşıyıcıdan gelen takip kodunu güncelle.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _trackingController,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: AppStrings.t('Takip numarası'),
                    hintText: AppStrings.t('Örn: TRK-2026-0001'),
                    prefixIcon: const Icon(Icons.qr_code_rounded),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      borderSide: BorderSide(
                        color: _carrierColor(_shipment.carrier),
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _carrierColor(_shipment.carrier),
                          _carrierColor(
                            _shipment.carrier,
                          ).withValues(alpha: 0.86),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: AppShadows.gradient(
                        _carrierColor(_shipment.carrier),
                      ),
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _isUpdating ? null : _updateTrackingNumber,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                      ),
                      icon: _isUpdating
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
                        AppStrings.t(
                          _isUpdating
                              ? 'Kaydediliyor...'
                              : 'Takip numarasını kaydet',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showStatusSheet() async {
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
      builder: (sheetContext) {
        return _ActionSheet(
          title: 'Durum akışı',
          subtitle: 'Gönderiyi yeni operasyon aşamasına taşı.',
          child: Column(
            children: [
              for (final status in ShipmentStatus.values) ...[
                _StatusChangeTile(
                  status: status,
                  isSelected: status == _shipment.status,
                  color: _statusColor(status),
                  icon: _statusIcon(status),
                  onTap: () => _updateShipmentStatus(status),
                ),
                if (status != ShipmentStatus.values.last)
                  const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );
  }

  String _freshnessLabel() {
    final lastDate =
        _shipment.deliveredAt ?? _shipment.shippedAt ?? _shipment.createdAt;
    final difference = DateTime.now().difference(lastDate);
    if (difference.inHours < 1) return AppStrings.t('Az önce güncellendi');
    if (difference.inHours < 24) {
      return AppStrings.t('${difference.inHours} sa önce hareket');
    }
    return AppStrings.t('${difference.inDays} gün önce hareket');
  }

  String _weightLabel() {
    if (_shipment.weight == null && _shipment.desi == null) {
      return AppStrings.t('Ölçü bekleniyor');
    }
    final weight = _shipment.weight != null
        ? '${_shipment.weight!.toStringAsFixed(1)} kg'
        : AppStrings.t('Ağırlık yok');
    final desi = _shipment.desi != null ? ' • ${_shipment.desi} desi' : '';
    return AppStrings.t('$weight$desi');
  }

  String _trackingLabel() {
    if (_shipment.trackingNumber == null || _shipment.trackingNumber!.isEmpty) {
      return AppStrings.t('Takip kodu bekleniyor');
    }
    return _shipment.trackingNumber!;
  }

  String _statusNarrative() {
    switch (_shipment.status) {
      case ShipmentStatus.pending:
        return AppStrings.t(
          'Gönderi henüz etiketlenmedi. Takip kodu ve taşıyıcı teyidi bekleniyor.',
        );
      case ShipmentStatus.labelCreated:
        return AppStrings.t(
          'Etiket üretildi. Paket çıkış hazırlığında tutuluyor.',
        );
      case ShipmentStatus.pickedUp:
        return AppStrings.t(
          'Taşıyıcı paketi teslim aldı. İlk aktarma bilgisi bekleniyor.',
        );
      case ShipmentStatus.inTransit:
        return AppStrings.t(
          'Gönderi dağıtım ağı içinde ilerliyor. Teslimata yaklaşan aşamada.',
        );
      case ShipmentStatus.delivered:
        return AppStrings.t(
          'Gönderi alıcıya teslim edildi. Operasyon akışı tamamlandı.',
        );
      case ShipmentStatus.returned:
        return AppStrings.t(
          'Gönderi iade sürecine döndü. Ters lojistik kontrolü gerekiyor.',
        );
      case ShipmentStatus.cancelled:
        return AppStrings.t(
          'Gönderi iptal edildi. Yeni sevkiyat oluşturulmadan devam edilmemeli.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final carrierColor = _carrierColor(_shipment.carrier);
    final statusColor = _statusColor(_shipment.status);
    final timelineStatuses = ShipmentStatus.values;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: _ShipmentBottomActions(
        isBusy: _isUpdating,
        hasLabel: _shipment.labelUrl != null,
        onTrackingTap: _showTrackingSheet,
        onPrimaryTap: _shipment.labelUrl != null
            ? _downloadLabel
            : _showStatusSheet,
        primaryLabel: _shipment.labelUrl != null
            ? 'Etiketi al'
            : 'Durum güncelle',
        primaryIcon: _shipment.labelUrl != null
            ? Icons.download_rounded
            : Icons.sync_alt_rounded,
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
            Positioned(
              top: -110,
              right: -70,
              child: _BackgroundOrb(
                size: 250,
                colors: [
                  carrierColor.withValues(alpha: 0.24),
                  carrierColor.withValues(alpha: 0),
                ],
              ),
            ),
            const Positioned(
              top: 260,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x2214B8A6), Color(0x0014B8A6)],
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
                        _TopBar(
                          onBack: () => Navigator.of(context).pop(_hasChanges),
                          onStatusTap: _showStatusSheet,
                        ),
                        const SizedBox(height: 18),
                        _ShipmentHeroCard(
                          shipment: _shipment,
                          carrierColor: carrierColor,
                          statusColor: statusColor,
                          statusIcon: _statusIcon(_shipment.status),
                          dateLabel: _dateFormat.format(_shipment.createdAt),
                          trackingLabel: _trackingLabel(),
                          onCopyTracking: _copyTracking,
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
                                    label: 'Aşama',
                                    value: _shipment.status.displayName,
                                    icon: _statusIcon(_shipment.status),
                                    color: statusColor,
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    label: 'Etiket',
                                    value: _shipment.labelUrl != null
                                        ? 'Hazır'
                                        : 'Bekleniyor',
                                    icon: _shipment.labelUrl != null
                                        ? Icons.verified_rounded
                                        : Icons.pending_actions_rounded,
                                    color: _shipment.labelUrl != null
                                        ? AppColors.secondary
                                        : AppColors.statusNew,
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    label: 'Paket',
                                    value: _weightLabel(),
                                    icon: Icons.inventory_2_rounded,
                                    color: carrierColor,
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    label: 'Canlılık',
                                    value: _freshnessLabel(),
                                    icon: Icons.bolt_rounded,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        const _SectionHeader(
                          eyebrow: 'SEVKİYAT DOSYASI',
                          title: 'Gönderi profili',
                          subtitle:
                              'Sipariş, alıcı ve taşıyıcı bilgileri tek akış içinde tutulur.',
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          title: 'Kimlik bilgileri',
                          color: carrierColor,
                          child: Column(
                            children: [
                              _InfoRow(
                                icon: Icons.receipt_long_rounded,
                                label: 'Sipariş numarası',
                                value: _shipment.orderNo,
                              ),
                              const Divider(height: 28),
                              _InfoRow(
                                icon: Icons.storefront_rounded,
                                label: 'Taşıyıcı',
                                value: _shipment.carrier.displayName,
                              ),
                              const Divider(height: 28),
                              _InfoRow(
                                icon: Icons.person_outline_rounded,
                                label: 'Müşteri',
                                value:
                                    _shipment.customerName ??
                                    'Alıcı bilgisi bekleniyor',
                              ),
                              if (_shipment.customerAddress != null) ...[
                                const Divider(height: 28),
                                _InfoRow(
                                  icon: Icons.location_on_outlined,
                                  label: 'Teslimat adresi',
                                  value: _shipment.customerAddress!,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          title: 'Operasyon akışı',
                          color: statusColor,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.lg,
                                  ),
                                ),
                                child: Text(
                                  _statusNarrative(),
                                  style: AppTextStyles.body.copyWith(
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _ActionPill(
                                    icon: Icons.qr_code_rounded,
                                    label: 'Takip güncelle',
                                    color: AppColors.primary,
                                    onTap: _showTrackingSheet,
                                  ),
                                  _ActionPill(
                                    icon: Icons.sync_alt_rounded,
                                    label: 'Durum akışı',
                                    color: statusColor,
                                    onTap: _showStatusSheet,
                                  ),
                                  _ActionPill(
                                    icon: Icons.download_rounded,
                                    label: _shipment.labelUrl != null
                                        ? 'Etiketi al'
                                        : 'Etiket bekleniyor',
                                    color: carrierColor,
                                    onTap: _shipment.labelUrl != null
                                        ? _downloadLabel
                                        : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          title: 'Durum zaman çizgisi',
                          color: AppColors.primary,
                          child: Column(
                            children: [
                              for (var i = 0; i < timelineStatuses.length; i++)
                                _TimelineTile(
                                  label: timelineStatuses[i].displayName,
                                  isActive:
                                      timelineStatuses[i] == _shipment.status,
                                  isCompleted:
                                      i <=
                                      timelineStatuses.indexOf(
                                        _shipment.status,
                                      ),
                                  isLast: i == timelineStatuses.length - 1,
                                  color: _statusColor(timelineStatuses[i]),
                                ),
                            ],
                          ),
                        ),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack, required this.onStatusTap});

  final VoidCallback onBack;
  final VoidCallback onStatusTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TopBarButton(icon: Icons.arrow_back_rounded, onTap: onBack),
        const Spacer(),
        _TopBarButton(icon: Icons.tune_rounded, onTap: onStatusTap),
      ],
    );
  }
}

class _TopBarButton extends StatelessWidget {
  const _TopBarButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.82),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Icon(icon, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _ShipmentHeroCard extends StatelessWidget {
  const _ShipmentHeroCard({
    required this.shipment,
    required this.carrierColor,
    required this.statusColor,
    required this.statusIcon,
    required this.dateLabel,
    required this.trackingLabel,
    required this.onCopyTracking,
  });

  final Shipment shipment;
  final Color carrierColor;
  final Color statusColor;
  final IconData statusIcon;
  final String dateLabel;
  final String trackingLabel;
  final VoidCallback onCopyTracking;

  @override
  Widget build(BuildContext context) {
    final canCopy =
        shipment.trackingNumber != null && shipment.trackingNumber!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [carrierColor, carrierColor.withValues(alpha: 0.82)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: AppShadows.gradient(carrierColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: const Icon(
                  Icons.local_shipping_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _HeroPill(
                          icon: statusIcon,
                          label: shipment.status.displayName,
                          color: Colors.white,
                          textColor: statusColor,
                        ),
                        _HeroPill(
                          icon: Icons.calendar_today_rounded,
                          label: dateLabel,
                          color: Colors.white.withValues(alpha: 0.16),
                          textColor: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      shipment.orderNo,
                      style: AppTextStyles.heading1.copyWith(
                        color: Colors.white,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      shipment.customerName ?? 'Müşteri bilgisi bekleniyor',
                      style: AppTextStyles.body.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.qr_code_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    trackingLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (canCopy)
                  InkWell(
                    onTap: onCopyTracking,
                    borderRadius: BorderRadius.circular(999),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.copy_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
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

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.textColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 6),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: textColor,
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
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.12)),
        boxShadow: AppShadows.card(color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.subtitle.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700),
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
          style: AppTextStyles.caption.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.t(title),
          style: AppTextStyles.heading1.copyWith(fontSize: 26),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.t(subtitle),
          style: AppTextStyles.bodySecondary.copyWith(height: 1.55),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.color,
    required this.child,
  });

  final String title;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: color.withValues(alpha: 0.12)),
        boxShadow: AppShadows.card(color),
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
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.layers_rounded, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppStrings.t(title),
                  style: AppTextStyles.heading3.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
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
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.textSecondary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.t(label), style: AppTextStyles.caption),
              const SizedBox(height: 6),
              Text(value, style: AppTextStyles.subtitle.copyWith(height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onTap == null
          ? const Color(0xFFF8FAFC)
          : color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: onTap == null ? AppColors.textSecondary : color,
              ),
              const SizedBox(width: 8),
              Text(
                AppStrings.t(label),
                style: AppTextStyles.caption.copyWith(
                  color: onTap == null ? AppColors.textSecondary : color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({
    required this.label,
    required this.isActive,
    required this.isCompleted,
    required this.isLast,
    required this.color,
  });

  final String label;
  final bool isActive;
  final bool isCompleted;
  final bool isLast;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final indicatorColor = isCompleted ? color : AppColors.border;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: indicatorColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isActive ? color : indicatorColor,
                  width: isActive ? 4 : 1.5,
                ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 32,
                margin: const EdgeInsets.symmetric(vertical: 4),
                color: indicatorColor.withValues(alpha: 0.4),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              AppStrings.t(label),
              style: AppTextStyles.body.copyWith(
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                color: isActive
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShipmentBottomActions extends StatelessWidget {
  const _ShipmentBottomActions({
    required this.isBusy,
    required this.hasLabel,
    required this.onTrackingTap,
    required this.onPrimaryTap,
    required this.primaryLabel,
    required this.primaryIcon,
  });

  final bool isBusy;
  final bool hasLabel;
  final VoidCallback onTrackingTap;
  final VoidCallback onPrimaryTap;
  final String primaryLabel;
  final IconData primaryIcon;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 58,
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : onTrackingTap,
                  icon: const Icon(Icons.qr_code_rounded),
                  label: Text(AppStrings.t('Takip no')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: hasLabel
                        ? const [Color(0xFF14B8A6), Color(0xFF0F766E)]
                        : const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppShadows.gradient(
                    hasLabel ? AppColors.statusShipping : AppColors.primary,
                  ),
                ),
                child: SizedBox(
                  height: 58,
                  child: ElevatedButton.icon(
                    onPressed: isBusy ? null : onPrimaryTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    icon: isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(primaryIcon),
                    label: Text(AppStrings.t(primaryLabel)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionSheet extends StatelessWidget {
  const _ActionSheet({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
              AppStrings.t(title),
              style: AppTextStyles.heading2.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.t(subtitle),
              style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class _StatusChangeTile extends StatelessWidget {
  const _StatusChangeTile({
    required this.status,
    required this.isSelected,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final ShipmentStatus status;
  final bool isSelected;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? color.withValues(alpha: 0.08)
          : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: isSelected ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  status.displayName,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle_rounded, color: color)
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
            ],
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
        child: SizedBox(width: size, height: size),
      ),
    );
  }
}
