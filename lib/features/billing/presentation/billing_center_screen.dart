import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/features/billing/application/billing_controller.dart';
import 'package:marketplace_ops/features/billing/infrastructure/invoice_pdf_document_builder.dart';
import 'package:marketplace_ops/features/billing/infrastructure/models/invoice.dart';
import 'package:marketplace_ops/features/billing/presentation/billing_pdf_preview_screen.dart';
import 'package:marketplace_ops/features/orders/application/orders_controller.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';

import '../../../core/theme/design_system.dart';

class BillingCenterScreen extends ConsumerStatefulWidget {
  const BillingCenterScreen({super.key});

  @override
  ConsumerState<BillingCenterScreen> createState() =>
      _BillingCenterScreenState();
}

class _BillingCenterScreenState extends ConsumerState<BillingCenterScreen> {
  DateFormat get _dateFormat =>
      DateFormat('dd MMM yyyy, HH:mm', AppStrings.dateLocale);
  final _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(billingControllerProvider.notifier).load();
    });
  }

  List<Invoice> _visibleInvoices(BillingState state) {
    final selected = state.selectedStatus;
    if (selected == null) return state.invoices;
    return state.invoices
        .where((invoice) => invoice.status == selected)
        .toList();
  }

  Color _statusColor(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.pending:
        return AppColors.statusOnHold;
      case InvoiceStatus.issued:
        return AppColors.secondary;
      case InvoiceStatus.cancelled:
        return AppColors.statusCancelled;
    }
  }

  IconData _statusIcon(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.pending:
        return Icons.schedule_rounded;
      case InvoiceStatus.issued:
        return Icons.verified_rounded;
      case InvoiceStatus.cancelled:
        return Icons.block_rounded;
    }
  }

  String _statusLabel(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.pending:
        return AppStrings.t('Bekliyor');
      case InvoiceStatus.issued:
        return AppStrings.t('Kesildi');
      case InvoiceStatus.cancelled:
        return AppStrings.t('İptal');
    }
  }

  String _statusDescription(Invoice invoice) {
    switch (invoice.status) {
      case InvoiceStatus.pending:
        return AppStrings.t('E-belge oluşturma kuyruğunda');
      case InvoiceStatus.issued:
        return AppStrings.t(
          invoice.hasPdf
              ? 'PDF belgesi hazır'
              : 'Belge kesildi, PDF bekleniyor',
        );
      case InvoiceStatus.cancelled:
        return AppStrings.t('Belge işlemi iptal edildi');
    }
  }

  String _formatMoney(double value) => _currencyFormat.format(value);

  String _filterLabel(InvoiceStatus? status) {
    if (status == null) return AppStrings.t('Tüm belgeler');
    return AppStrings.t(switch (status) {
      InvoiceStatus.pending => 'Bekleyen akışı',
      InvoiceStatus.issued => 'Kesilen belgeler',
      InvoiceStatus.cancelled => 'İptal edilenler',
    });
  }

  void _copyValue(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('$label kopyalandı')),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }

  String _normalizeOrderRef(String value) {
    return value.replaceAll('#', '').trim().toUpperCase();
  }

  Future<void> _openInvoicePdf(Invoice invoice) async {
    final companySettings = await ref
        .read(settingsRepositoryProvider)
        .fetchCompanySettings();
    final orders = await ref.read(ordersRepositoryProvider).fetchOrders();
    final authState = ref.read(authControllerProvider);

    final normalizedInvoiceOrder = _normalizeOrderRef(invoice.orderId);
    Order? order;
    for (final candidate in orders) {
      if (_normalizeOrderRef(candidate.orderNo) == normalizedInvoiceOrder) {
        order = candidate;
        break;
      }
    }

    final document = InvoicePdfDocumentBuilder.build(
      invoice: invoice,
      companySettings: companySettings,
      authState: authState,
      order: order,
    );

    if (!document.validation.canGenerate) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(AppStrings.t('Belge oluşturulamadı')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t(
                    'Veri doğruluğu için aşağıdaki alanlar tamamlanmadan PDF üretilmedi:',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ...document.validation.blockingIssues.map(
                  (issue) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(AppStrings.t('- $issue')),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(AppStrings.t('Kapat')),
              ),
            ],
          );
        },
      );
      return;
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BillingPdfPreviewScreen(document: document),
      ),
    );
  }

  void _showInvoiceDetails(Invoice invoice) {
    final statusColor = _statusColor(invoice.status);
    final pageContext = context;

    showModalBottomSheet<void>(
      context: pageContext,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (modalContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom:
                MediaQuery.of(modalContext).viewInsets.bottom + AppSpacing.lg,
            top: AppSpacing.xxxl,
          ),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 40,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: AppGradients.forChannel(
                            invoice.channelName,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invoice.displayInvoiceNo,
                              style: AppTextStyles.heading3,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              AppStrings.t(
                                '${invoice.orderId} · ${invoice.customerName}',
                              ),
                              style: AppTextStyles.bodySecondary,
                            ),
                          ],
                        ),
                      ),
                      _StatusPill(
                        label: _statusLabel(invoice.status),
                        icon: _statusIcon(invoice.status),
                        color: statusColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      children: [
                        _DetailRow(
                          label: 'Belge durumu',
                          value: _statusDescription(invoice),
                        ),
                        _DetailRow(label: 'Siparis no', value: invoice.orderId),
                        _DetailRow(
                          label: 'Fatura no',
                          value: invoice.displayInvoiceNo,
                        ),
                        _DetailRow(
                          label: 'Alici kimligi',
                          value: invoice.displayBuyerIdentity,
                        ),
                        _DetailRow(label: 'Senaryo', value: invoice.scenario),
                        _DetailRow(label: 'Kanal', value: invoice.channelName),
                        _DetailRow(
                          label: 'ETTN',
                          value: (invoice.ettn ?? '').isEmpty
                              ? 'ETTN bekleniyor'
                              : invoice.ettn!.toUpperCase(),
                        ),
                        _DetailRow(
                          label: 'Islem tarihi',
                          value: _dateFormat.format(invoice.date),
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: _AmountBlock(
                          label: 'Ara toplam',
                          value: _formatMoney(invoice.netTotal),
                          tone: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _AmountBlock(
                          label: 'KDV',
                          value: _formatMoney(invoice.taxTotal),
                          tone: AppColors.statusOnHold,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _AmountBlock(
                          label: 'Genel toplam',
                          value: _formatMoney(invoice.total),
                          tone: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _copyValue('Siparis no', invoice.orderId),
                          icon: const Icon(Icons.copy_rounded),
                          label: Text(AppStrings.t('Siparisi kopyala')),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            Navigator.of(modalContext).pop();
                            await _openInvoicePdf(invoice);
                          },
                          icon: Icon(
                            invoice.hasPdf
                                ? Icons.visibility_rounded
                                : Icons.receipt_long_rounded,
                          ),
                          label: Text(
                            invoice.hasPdf ? 'PDF onizle' : 'Belge olustur',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (invoice.hasPdf) ...[
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _copyValue('PDF baglantisi', invoice.pdfUrl!),
                        icon: const Icon(Icons.link_rounded),
                        label: Text(AppStrings.t('PDF baglantisini kopyala')),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(billingControllerProvider);
    final visibleInvoices = _visibleInvoices(state);
    final allInvoices = state.invoices;
    final totalAmount = allInvoices.fold<double>(
      0,
      (sum, invoice) => sum + invoice.total,
    );
    final totalTax = allInvoices.fold<double>(
      0,
      (sum, invoice) => sum + invoice.taxTotal,
    );
    final pendingCount = allInvoices
        .where((invoice) => invoice.status == InvoiceStatus.pending)
        .length;
    final issuedCount = allInvoices
        .where((invoice) => invoice.status == InvoiceStatus.issued)
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          AppStrings.t('Fatura Merkezi'),
          style: AppTextStyles.heading2.copyWith(fontSize: 24),
        ),
        actions: [
          IconButton(
            onPressed: () =>
                ref.read(billingControllerProvider.notifier).load(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Yenile',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(billingControllerProvider.notifier).load(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.sm,
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BillingHero(
                      filterLabel: _filterLabel(state.selectedStatus),
                      totalCount: allInvoices.length,
                      pendingCount: pendingCount,
                      issuedCount: issuedCount,
                      totalAmount: _formatMoney(totalAmount),
                      totalTax: _formatMoney(totalTax),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _FilterSection(
                      selectedStatus: state.selectedStatus,
                      onSelected: (status) => ref
                          .read(billingControllerProvider.notifier)
                          .changeFilter(status),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (state.isLoading && allInvoices.isEmpty)
                      const _BillingLoadingState()
                    else if (state.errorMessage != null && allInvoices.isEmpty)
                      _BillingErrorState(
                        message: state.errorMessage!,
                        onRetry: () =>
                            ref.read(billingControllerProvider.notifier).load(),
                      )
                    else if (visibleInvoices.isEmpty)
                      _BillingEmptyState(
                        status: state.selectedStatus,
                        onReset: () => ref
                            .read(billingControllerProvider.notifier)
                            .changeFilter(null),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                AppStrings.t('Belge Akisi'),
                                style: AppTextStyles.heading3,
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  AppStrings.t(
                                    '${visibleInvoices.length} kayit',
                                  ),
                                  style: AppTextStyles.caption.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ...visibleInvoices.map(
                            (invoice) => Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: _InvoiceCard(
                                invoice: invoice,
                                formatMoney: _formatMoney,
                                formatDate: (date) => _dateFormat.format(date),
                                statusLabel: _statusLabel(invoice.status),
                                statusColor: _statusColor(invoice.status),
                                statusIcon: _statusIcon(invoice.status),
                                statusDescription: _statusDescription(invoice),
                                onTap: () => _showInvoiceDetails(invoice),
                              ),
                            ),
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
    );
  }
}

class _BillingHero extends StatelessWidget {
  const _BillingHero({
    required this.filterLabel,
    required this.totalCount,
    required this.pendingCount,
    required this.issuedCount,
    required this.totalAmount,
    required this.totalTax,
  });

  final String filterLabel;
  final int totalCount;
  final int pendingCount;
  final int issuedCount;
  final String totalAmount;
  final String totalTax;

  @override
  Widget build(BuildContext context) {
    final availableWidth =
        MediaQuery.of(context).size.width - (AppSpacing.pageHorizontal * 2);
    final tileWidth = (availableWidth - AppSpacing.md) / 2;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF0F766E)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.20),
            blurRadius: 32,
            offset: const Offset(0, 18),
          ),
        ],
      ),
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
                      AppStrings.t('Belge akisi tek ekranda'),
                      style: AppTextStyles.heading2.copyWith(
                        color: Colors.white,
                        fontSize: 24,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.t(
                        'Kesilen, bekleyen ve iptal edilen tum e-belgeleri daha okunur bir operasyon panelinde takip et.',
                      ),
                      style: AppTextStyles.body.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                  ),
                ),
                child: Text(
                  filterLabel,
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              SizedBox(
                width: tileWidth,
                child: _HeroMetric(
                  icon: Icons.receipt_long_rounded,
                  label: 'Toplam belge',
                  value: '$totalCount',
                ),
              ),
              SizedBox(
                width: tileWidth,
                child: _HeroMetric(
                  icon: Icons.hourglass_top_rounded,
                  label: 'Bekleyen',
                  value: '$pendingCount',
                ),
              ),
              SizedBox(
                width: tileWidth,
                child: _HeroMetric(
                  icon: Icons.paid_rounded,
                  label: 'Toplam tutar',
                  value: totalAmount,
                ),
              ),
              SizedBox(
                width: tileWidth,
                child: _HeroMetric(
                  icon: Icons.verified_rounded,
                  label: 'Kesilen / KDV',
                  value: '$issuedCount belge · $totalTax',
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
  const _HeroMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTextStyles.subtitle.copyWith(
              color: Colors.white,
              fontSize: 15,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({
    required this.selectedStatus,
    required this.onSelected,
  });

  final InvoiceStatus? selectedStatus;
  final ValueChanged<InvoiceStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.t('Durum filtresi'), style: AppTextStyles.heading3),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _FilterChip(
              label: 'Tumu',
              selected: selectedStatus == null,
              color: AppColors.primary,
              onTap: () => onSelected(null),
            ),
            _FilterChip(
              label: 'Bekleyen',
              selected: selectedStatus == InvoiceStatus.pending,
              color: AppColors.statusOnHold,
              onTap: () => onSelected(InvoiceStatus.pending),
            ),
            _FilterChip(
              label: 'Kesilen',
              selected: selectedStatus == InvoiceStatus.issued,
              color: AppColors.secondary,
              onTap: () => onSelected(InvoiceStatus.issued),
            ),
            _FilterChip(
              label: 'Iptal',
              selected: selectedStatus == InvoiceStatus.cancelled,
              color: AppColors.statusCancelled,
              onTap: () => onSelected(InvoiceStatus.cancelled),
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: AnimatedContainer(
        duration: AppDurations.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: selected ? color : AppColors.border),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.22),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Text(
          AppStrings.t(label),
          style: AppTextStyles.body.copyWith(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.invoice,
    required this.formatMoney,
    required this.formatDate,
    required this.statusLabel,
    required this.statusColor,
    required this.statusIcon,
    required this.statusDescription,
    required this.onTap,
  });

  final Invoice invoice;
  final String Function(double value) formatMoney;
  final String Function(DateTime date) formatDate;
  final String statusLabel;
  final Color statusColor;
  final IconData statusIcon;
  final String statusDescription;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.05),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: AppGradients.forChannel(invoice.channelName),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          invoice.displayInvoiceNo,
                          style: AppTextStyles.subtitle.copyWith(fontSize: 17),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          AppStrings.t(
                            '${invoice.orderId} · ${invoice.customerName}',
                          ),
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatMoney(invoice.total),
                        style: AppTextStyles.subtitle.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        formatDate(invoice.date),
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _InfoTag(
                    icon: Icons.storefront_rounded,
                    label: invoice.channelName,
                  ),
                  _InfoTag(
                    icon: Icons.shopping_bag_rounded,
                    label: invoice.orderId,
                  ),
                  _InfoTag(
                    icon: Icons.verified_user_rounded,
                    label: invoice.scenario,
                  ),
                  _InfoTag(
                    icon: invoice.hasPdf
                        ? Icons.picture_as_pdf_rounded
                        : Icons.hourglass_bottom_rounded,
                    label: AppStrings.t(
                      invoice.hasPdf ? 'PDF hazır' : 'PDF bekleniyor',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: _InlineAmount(
                      label: 'Ara toplam',
                      value: formatMoney(invoice.netTotal),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _InlineAmount(
                      label: 'KDV',
                      value: formatMoney(invoice.taxTotal),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _InlineAmount(
                      label: 'Belge',
                      value: AppStrings.t(
                        invoice.hasInvoiceNumber ? 'Hazır' : 'Taslak',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  _StatusPill(
                    label: statusLabel,
                    icon: statusIcon,
                    color: statusColor,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      statusDescription,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineAmount extends StatelessWidget {
  const _InlineAmount({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.t(label), style: AppTextStyles.small),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({required this.icon, required this.label});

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
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.xs),
          Text(AppStrings.t(label), style: AppTextStyles.caption),
        ],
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: AppSpacing.xs),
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

class _AmountBlock extends StatelessWidget {
  const _AmountBlock({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.t(label), style: AppTextStyles.small),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTextStyles.subtitle.copyWith(
              fontSize: 15,
              color: AppColors.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(AppStrings.t(label), style: AppTextStyles.caption),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (!isLast) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _BillingLoadingState extends StatelessWidget {
  const _BillingLoadingState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _BillingErrorState extends StatelessWidget {
  const _BillingErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 48,
            color: AppColors.statusCancelled,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppStrings.t('Fatura akisi yuklenemedi'),
            style: AppTextStyles.heading3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings.t(message),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(AppStrings.t('Tekrar dene')),
          ),
        ],
      ),
    );
  }
}

class _BillingEmptyState extends StatelessWidget {
  const _BillingEmptyState({required this.status, required this.onReset});

  final InvoiceStatus? status;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final subtitle = switch (status) {
      InvoiceStatus.pending =>
        'Bekleyen filtrede su anda islenecek belge bulunmuyor.',
      InvoiceStatus.issued => 'Kesilen filtrede gosterilecek belge bulunmuyor.',
      InvoiceStatus.cancelled => 'Iptal edilmis belge kaydi bulunmuyor.',
      null => 'Supabase tarafinda henuz belge kaydi olusmamis.',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              size: 34,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(AppStrings.t('Belge bulunamadi'), style: AppTextStyles.heading3),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings.t(subtitle),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary,
          ),
          if (status != null) ...[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.filter_alt_off_rounded),
              label: Text(AppStrings.t('Tumunu goster')),
            ),
          ],
        ],
      ),
    );
  }
}
