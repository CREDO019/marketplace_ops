import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:marketplace_ops/features/billing/infrastructure/invoice_pdf_service.dart';
import 'package:marketplace_ops/features/billing/infrastructure/models/invoice_pdf_document.dart';

import '../../../core/theme/design_system.dart';

class BillingPdfPreviewScreen extends StatefulWidget {
  const BillingPdfPreviewScreen({super.key, required this.document});

  final InvoicePdfDocument document;

  @override
  State<BillingPdfPreviewScreen> createState() =>
      _BillingPdfPreviewScreenState();
}

class _BillingPdfPreviewScreenState extends State<BillingPdfPreviewScreen> {
  late final Future<Uint8List> _pdfFuture;
  final GlobalKey _shareButtonKey = GlobalKey();
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _pdfFuture = InvoicePdfService.build(widget.document);
  }

  String get _filename {
    final rawName = widget.document.invoiceNumber.isEmpty
        ? widget.document.orderNumber
        : widget.document.invoiceNumber;
    final normalized = rawName
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    return '${normalized.isEmpty ? 'e_belge' : normalized}.pdf';
  }

  Future<File> _persistPdf(Uint8List bytes) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$_filename');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> _sharePdf(Uint8List bytes) async {
    if (_isSharing) return;

    setState(() => _isSharing = true);
    final shareContext = _shareButtonKey.currentContext ?? context;
    final renderObject = shareContext.findRenderObject();
    final shareOrigin = renderObject is RenderBox
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : const Rect.fromLTWH(0, 0, 1, 1);
    try {
      final file = await _persistPdf(bytes);
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: widget.document.title,
        text: '${widget.document.title} - ${widget.document.orderNumber}',
        sharePositionOrigin: shareOrigin,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('PDF paylasilamadi: $error')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  Future<void> _savePdf(Uint8List bytes) async {
    final file = await _persistPdf(bytes);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('PDF kaydedildi: ${file.path}')),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final document = widget.document;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          document.invoiceNumber.isEmpty
              ? document.title
              : document.invoiceNumber,
        ),
      ),
      body: FutureBuilder<Uint8List>(
        future: _pdfFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: AppColors.statusCancelled,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      AppStrings.t('PDF olusturulamadi'),
                      style: AppTextStyles.heading3,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.t('${snapshot.error}'),
                      style: AppTextStyles.bodySecondary,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          final bytes = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.title,
                      style: AppTextStyles.heading2.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      document.invoiceNumber.isEmpty
                          ? document.orderNumber
                          : document.invoiceNumber,
                      style: AppTextStyles.body.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _MetaChip(
                          label: document.scenario,
                          icon: Icons.account_tree_outlined,
                        ),
                        _MetaChip(
                          label: document.displayEttn,
                          icon: Icons.verified_outlined,
                        ),
                        _MetaChip(
                          label: _filename,
                          icon: Icons.picture_as_pdf_outlined,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('Belge ozeti'),
                      style: AppTextStyles.heading3,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _SummaryRow(label: 'Siparis', value: document.orderNumber),
                    _SummaryRow(label: 'Alici', value: document.buyerName),
                    _SummaryRow(
                      label: 'Tutar',
                      value:
                          '${document.currencyCode} ${document.grandTotal.toStringAsFixed(2)}',
                    ),
                    _SummaryRow(
                      label: 'Durum',
                      value: document.validation.isDraft
                          ? 'Taslak / kontrol gerekli'
                          : 'Hazir',
                      isLast: true,
                    ),
                  ],
                ),
              ),
              if (document.validation.warnings.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t('Veri uyarilari'),
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF9A3412),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...document.validation.warnings.map(
                        (warning) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            AppStrings.t('- $warning'),
                            style: AppTextStyles.caption,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                key: _shareButtonKey,
                onPressed: _isSharing ? null : () => _sharePdf(bytes),
                icon: _isSharing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(_isSharing ? 'Paylasiliyor' : 'PDF paylas'),
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => _savePdf(bytes),
                icon: const Icon(Icons.download_rounded),
                label: Text(AppStrings.t('Cihaza kaydet')),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              AppStrings.t(label),
              style: AppTextStyles.caption.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              AppStrings.t(label),
              style: AppTextStyles.bodySecondary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
