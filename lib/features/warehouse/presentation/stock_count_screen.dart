import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/warehouse/application/stock_count_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/stock_count_session.dart';
import 'package:marketplace_ops/shared/widgets/barcode_scanner_screen.dart';

class StockCountScreen extends ConsumerStatefulWidget {
  const StockCountScreen({super.key});

  @override
  ConsumerState<StockCountScreen> createState() => _StockCountScreenState();
}

class _StockCountScreenState extends ConsumerState<StockCountScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String? _highlightedLineId;
  bool _autoIncrementOnScan = false;
  String? _lastScannedCode;
  String? _lastScannedLabel;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(stockCountControllerProvider.notifier).load(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    return ref.read(stockCountControllerProvider.notifier).load();
  }

  Future<void> _save() async {
    final success = await ref
        .read(stockCountControllerProvider.notifier)
        .save();
    if (!mounted) return;

    final state = ref.read(stockCountControllerProvider);
    final message = success
        ? AppStrings.t('Stok sayımı kaydedildi.')
        : AppStrings.t(state.errorMessage ?? 'Stok sayımı kaydedilemedi.');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: success
            ? AppColors.secondary
            : AppColors.statusCancelled,
      ),
    );
  }

  void _handleSearchChanged(String value) {
    if (_highlightedLineId != null && value.trim().isEmpty) {
      setState(() => _highlightedLineId = null);
    }
    ref.read(stockCountControllerProvider.notifier).setSearchQuery(value);
  }

  void _focusSearch() {
    _searchFocusNode.requestFocus();
  }

  void _clearScannerInput() {
    _searchController.clear();
    ref.read(stockCountControllerProvider.notifier).setSearchQuery('');
  }

  Future<void> _openCameraScanner(List<StockCountLine> sourceLines) async {
    final scannedCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => BarcodeScannerScreen(
          title: AppStrings.t('Stok kalemini tara'),
          subtitle: AppStrings.t(
            'Barkodu kameraya göster. Eşleşen SKU ya da barkod otomatik bulunup vurgulanacak.',
          ),
        ),
      ),
    );
    if (!mounted || scannedCode == null) return;

    final normalized = scannedCode.trim();
    if (normalized.isEmpty) return;

    _applyScanQuery(normalized, sourceLines, restoreFocus: false);
  }

  void _handleSearchSubmitted(String value, List<StockCountLine> sourceLines) {
    final query = value.trim();
    if (query.isEmpty) return;

    _applyScanQuery(query, sourceLines);
  }

  void _applyScanQuery(
    String query,
    List<StockCountLine> sourceLines, {
    bool restoreFocus = true,
  }) {
    final normalized = query.trim();
    if (normalized.isEmpty) return;

    final exactMatch = _findExactMatch(sourceLines, normalized);
    if (exactMatch != null) {
      final canAutoIncrement =
          _autoIncrementOnScan &&
          ref.read(stockCountControllerProvider).session?.status !=
              'reconciled';
      if (canAutoIncrement) {
        ref
            .read(stockCountControllerProvider.notifier)
            .adjustCount(exactMatch.id, 1);
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }

      setState(() {
        _highlightedLineId = exactMatch.id;
        _lastScannedCode = normalized;
        _lastScannedLabel = canAutoIncrement
            ? '${exactMatch.productName} +1'
            : exactMatch.productName;
      });
      _clearScannerInput();
      if (restoreFocus) _focusSearch();
      return;
    }

    final hasPartialMatch = sourceLines.any((line) {
      final normalizedLower = normalized.toLowerCase();
      return line.sku.toLowerCase().contains(normalizedLower) ||
          (line.barcode ?? '').toLowerCase().contains(normalizedLower) ||
          line.productName.toLowerCase().contains(normalizedLower) ||
          line.location.toLowerCase().contains(normalizedLower);
    });

    if (hasPartialMatch) {
      setState(() {
        _highlightedLineId = null;
        _lastScannedCode = null;
        _lastScannedLabel = null;
      });
      return;
    }

    setState(() {
      _highlightedLineId = null;
      _lastScannedCode = null;
      _lastScannedLabel = null;
    });
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t('Okutulan barkod için eşleşen ürün bulunamadı.'),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.statusCancelled,
      ),
    );
    _clearScannerInput();
    if (restoreFocus) _focusSearch();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockCountControllerProvider);
    final session = state.session;
    final filteredLines = _filteredLines(session, state.searchQuery);
    final presentedLines = _presentedLines(filteredLines);
    final lineCount = session?.lines.length ?? 0;
    final matchedCount =
        session?.lines.where((line) => !line.hasVariance).length ?? 0;
    final varianceCount = session?.varianceLineCount ?? 0;
    final completionRate = lineCount == 0
        ? 0.0
        : (matchedCount / lineCount).clamp(0.0, 1.0).toDouble();

    final content = <Widget>[
      Row(
        children: [
          _TopButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const Spacer(),
          _TopButton(
            icon: Icons.refresh_rounded,
            isPrimary: true,
            onTap: _refresh,
          ),
        ],
      ),
      const SizedBox(height: 18),
    ];

    if (state.isLoading && session == null) {
      content.add(const _CountLoadingCard());
    } else if (state.errorMessage != null && session == null) {
      content.add(
        _FeedbackCard(
          icon: Icons.error_outline_rounded,
          title: AppStrings.t('Sayım yüklenemedi'),
          message: state.errorMessage!,
          actionLabel: AppStrings.t('Tekrar dene'),
          onAction: _refresh,
        ),
      );
    } else if (session == null) {
      content.add(
        _FeedbackCard(
          icon: Icons.inventory_2_outlined,
          title: AppStrings.t('Aktif sayım yok'),
          message: AppStrings.t(
            'Yeni bir sayım oturumu oluştuğunda kalemler burada görünür.',
          ),
        ),
      );
    } else {
      content.add(
        _CountHero(
          session: session,
          completionRate: completionRate,
          matchedCount: matchedCount,
          varianceCount: varianceCount,
        ),
      );
      content.add(const SizedBox(height: 24));
      content.add(
        _SearchCard(
          controller: _searchController,
          focusNode: _searchFocusNode,
          query: state.searchQuery,
          autoIncrementOnScan: _autoIncrementOnScan,
          canAutoIncrement: session.status != 'reconciled',
          lastScannedCode: _lastScannedCode,
          lastScannedLabel: _lastScannedLabel,
          onChanged: _handleSearchChanged,
          onSubmitted: (value) => _handleSearchSubmitted(value, session.lines),
          onFocusRequested: _focusSearch,
          onCameraRequested: () => _openCameraScanner(session.lines),
          onAutoIncrementChanged: (value) {
            setState(() => _autoIncrementOnScan = value);
          },
          onClear: () {
            _searchController.clear();
            setState(() {
              _highlightedLineId = null;
              _lastScannedCode = null;
              _lastScannedLabel = null;
            });
            ref.read(stockCountControllerProvider.notifier).setSearchQuery('');
          },
        ),
      );
      if (state.errorMessage != null) {
        content.add(const SizedBox(height: 16));
        content.add(_InlineErrorCard(message: state.errorMessage!));
      }
      content.add(const SizedBox(height: 24));
      content.add(
        _SectionTitle(
          eyebrow: AppStrings.t('Canlı sayım'),
          title: AppStrings.t('Raf kalemleri'),
          subtitle: AppStrings.t(
            'Fark sinyallerini, lokasyonları ve anlık adet güncellemelerini tek yüzeyde yönet.',
          ),
          trailing: _TinyBadge(
            label: AppStrings.t('${filteredLines.length} satır'),
            color: const Color(0xFF0F766E),
          ),
        ),
      );
      content.add(const SizedBox(height: 14));
      content.add(
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _SignalPill(
              icon: Icons.verified_rounded,
              label: AppStrings.t('$matchedCount tam eşleşme'),
              color: AppColors.primary,
            ),
            _SignalPill(
              icon: Icons.warning_amber_rounded,
              label: AppStrings.t('$varianceCount fark sinyali'),
              color: varianceCount == 0
                  ? const Color(0xFF475569)
                  : AppColors.statusCancelled,
            ),
            _SignalPill(
              icon: Icons.assessment_rounded,
              label: AppStrings.t('Varyans ${_formatSigned(session.variance)}'),
              color: _varianceTone(session.variance),
            ),
          ],
        ),
      );
      content.add(const SizedBox(height: 14));

      if (filteredLines.isEmpty) {
        content.add(
          _FeedbackCard(
            icon: Icons.search_off_rounded,
            title: AppStrings.t('Sonuc bulunamadı'),
            message: AppStrings.t(
              'Arama filtresini temizlediğinizde tüm stok kalemleri tekrar görünür.',
            ),
          ),
        );
      } else {
        for (final line in presentedLines) {
          content.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _CountLineCard(
                line: line,
                isHighlighted: _highlightedLineId == line.id,
                onIncrease: () => ref
                    .read(stockCountControllerProvider.notifier)
                    .adjustCount(line.id, 1),
                onDecrease: () => ref
                    .read(stockCountControllerProvider.notifier)
                    .adjustCount(line.id, -1),
              ),
            ),
          );
        }
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: session == null
          ? null
          : _BottomActionBar(
              isSaving: state.isSaving,
              isCompleted: session.status == 'reconciled',
              variance: session.variance,
              onPressed: state.isSaving || session.status == 'reconciled'
                  ? null
                  : _save,
            ),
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
              top: -110,
              right: -36,
              child: _CountOrb(
                size: 220,
                colors: [Color(0x332563EB), Color(0x002563EB)],
              ),
            ),
            const Positioned(
              top: 240,
              left: -84,
              child: _CountOrb(
                size: 210,
                colors: [Color(0x2210B981), Color(0x0010B981)],
              ),
            ),
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed(content),
                      ),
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

  List<StockCountLine> _filteredLines(
    StockCountSession? session,
    String query,
  ) {
    final lines = session?.lines ?? const <StockCountLine>[];
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return lines;

    return lines
        .where((line) {
          return line.sku.toLowerCase().contains(normalized) ||
              (line.barcode ?? '').toLowerCase().contains(normalized) ||
              line.productName.toLowerCase().contains(normalized) ||
              line.location.toLowerCase().contains(normalized);
        })
        .toList(growable: false);
  }

  StockCountLine? _findExactMatch(List<StockCountLine> lines, String query) {
    final normalized = query.trim().toLowerCase();
    for (final line in lines) {
      if (line.sku.toLowerCase() == normalized) return line;
      if ((line.barcode ?? '').toLowerCase() == normalized) return line;
    }
    return null;
  }

  List<StockCountLine> _presentedLines(List<StockCountLine> lines) {
    final highlightedId = _highlightedLineId;
    if (highlightedId == null) return lines;

    final next = [...lines];
    next.sort((a, b) {
      final aHighlighted = a.id == highlightedId ? 1 : 0;
      final bHighlighted = b.id == highlightedId ? 1 : 0;
      return bHighlighted.compareTo(aHighlighted);
    });
    return next;
  }

  String _formatSigned(int value) => value > 0 ? '+$value' : '$value';

  Color _varianceTone(int variance) {
    if (variance == 0) return AppColors.primary;
    return variance > 0 ? AppColors.secondary : AppColors.statusCancelled;
  }
}

class _CountOrb extends StatelessWidget {
  const _CountOrb({required this.size, required this.colors});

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

class _TopButton extends StatelessWidget {
  const _TopButton({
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
        gradient: isPrimary ? AppGradients.secondary : null,
        color: isPrimary ? null : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPrimary ? Colors.transparent : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: (isPrimary ? AppColors.secondary : AppColors.textPrimary)
                .withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 12),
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

class _CountHero extends StatelessWidget {
  const _CountHero({
    required this.session,
    required this.completionRate,
    required this.matchedCount,
    required this.varianceCount,
  });

  final StockCountSession session;
  final double completionRate;
  final int matchedCount;
  final int varianceCount;

  Color get _statusTone {
    switch (session.status) {
      case 'reconciled':
        return const Color(0xFFDCFCE7);
      case 'counting':
        return const Color(0xFFFDE68A);
      default:
        return const Color(0xFFDBEAFE);
    }
  }

  Color get _statusTextTone {
    switch (session.status) {
      case 'reconciled':
        return const Color(0xFF166534);
      case 'counting':
        return const Color(0xFF92400E);
      default:
        return const Color(0xFF1D4ED8);
    }
  }

  String get _statusLabel {
    switch (session.status) {
      case 'reconciled':
        return AppStrings.t('Mutabık');
      case 'counting':
        return AppStrings.t('Canlı');
      default:
        return AppStrings.t('Taslak');
    }
  }

  @override
  Widget build(BuildContext context) {
    final progressLabel = '${(completionRate * 100).round()}%';
    final varianceColor = session.variance == 0
        ? Colors.white
        : session.variance > 0
        ? const Color(0xFFBBF7D0)
        : const Color(0xFFFECACA);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF052E2B), Color(0xFF0F766E), Color(0xFF1D4ED8)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.28),
            blurRadius: 36,
            offset: const Offset(0, 20),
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
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: const Icon(
                  Icons.fact_check_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('Stok sayım oturumu'),
                      style: AppTextStyles.heading2.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t(
                        'Raf sinyallerini tek ekranda doğrula, farkları kapat ve sayımı mutabık hale getir.',
                      ),
                      style: AppTextStyles.body.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroChip(icon: Icons.tag_rounded, label: session.countNo),
              _HeroChip(
                icon: Icons.warehouse_rounded,
                label: session.warehouseName,
              ),
              if (session.binName != null && session.binName!.isNotEmpty)
                _HeroChip(
                  icon: Icons.grid_view_rounded,
                  label: session.binName!,
                ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: _statusTone,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: _statusTextTone,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _statusLabel,
                      style: AppTextStyles.caption.copyWith(
                        color: _statusTextTone,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        label: AppStrings.t('Eşleşme'),
                        value: progressLabel,
                      ),
                    ),
                    Expanded(
                      child: _HeroMetric(
                        label: AppStrings.t('Kalem'),
                        value: '${session.lines.length}',
                      ),
                    ),
                    Expanded(
                      child: _HeroMetric(
                        label: AppStrings.t('Varyans'),
                        value: session.variance > 0
                            ? '+${session.variance}'
                            : '${session.variance}',
                        valueColor: varianceColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: completionRate,
                    minHeight: 10,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      AppStrings.t('$matchedCount satır doğrulandı'),
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      AppStrings.t('$varianceCount satır sinyal veriyor'),
                      style: AppTextStyles.caption.copyWith(
                        color: varianceCount == 0
                            ? Colors.white.withValues(alpha: 0.82)
                            : const Color(0xFFFECACA),
                        fontWeight: FontWeight.w700,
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

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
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

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: AppTextStyles.heading3.copyWith(
            color: valueColor ?? Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: Colors.white.withValues(alpha: 0.76),
          ),
        ),
      ],
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard({
    required this.controller,
    required this.focusNode,
    required this.query,
    required this.autoIncrementOnScan,
    required this.canAutoIncrement,
    required this.lastScannedCode,
    required this.lastScannedLabel,
    required this.onChanged,
    required this.onSubmitted,
    required this.onFocusRequested,
    required this.onCameraRequested,
    required this.onAutoIncrementChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String query;
  final bool autoIncrementOnScan;
  final bool canAutoIncrement;
  final String? lastScannedCode;
  final String? lastScannedLabel;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onFocusRequested;
  final VoidCallback onCameraRequested;
  final ValueChanged<bool> onAutoIncrementChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              border: InputBorder.none,
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: AppStrings.t('SKU / barkod / ürün adı / raf'),
              hintStyle: AppTextStyles.subtitle.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.qr_code_scanner_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(
                        'Okutucu Enter gönderdiğinde eşleşen kalem vurgulanır. Kamerayla tek tarama da desteklenir.',
                      ),
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: onCameraRequested,
                          icon: const Icon(
                            Icons.photo_camera_back_rounded,
                            size: 16,
                          ),
                          label: Text(AppStrings.t('Kamerayla tara')),
                        ),
                        TextButton.icon(
                          onPressed: onFocusRequested,
                          icon: const Icon(
                            Icons.center_focus_strong_rounded,
                            size: 16,
                          ),
                          label: Text(AppStrings.t('Barkod odağı')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (autoIncrementOnScan
                                    ? AppColors.secondary
                                    : AppColors.primary)
                                .withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                autoIncrementOnScan
                                    ? Icons.add_task_rounded
                                    : Icons.center_focus_strong_rounded,
                                size: 18,
                                color: autoIncrementOnScan
                                    ? AppColors.secondary
                                    : AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  autoIncrementOnScan
                                      ? AppStrings.t('Tarama modu: Otomatik +1')
                                      : AppStrings.t('Tarama modu: Sadece bul'),
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Switch.adaptive(
                                value: autoIncrementOnScan,
                                onChanged: canAutoIncrement
                                    ? onAutoIncrementChanged
                                    : null,
                                activeThumbColor: AppColors.secondary,
                                activeTrackColor: AppColors.secondary
                                    .withValues(alpha: 0.32),
                              ),
                            ],
                          ),
                          Text(
                            canAutoIncrement
                                ? autoIncrementOnScan
                                      ? AppStrings.t(
                                          'Eşleşen barkod bulunduğunda sayım otomatik 1 adet artar.',
                                        )
                                      : AppStrings.t(
                                          'Eşleşen barkod sadece ilgili kalemi bulur ve vurgular.',
                                        )
                                : AppStrings.t(
                                    'Bu sayım reconcile edildiği için otomatik artış kapalı tutulur.',
                                  ),
                            style: AppTextStyles.small.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                            ),
                          ),
                          if (lastScannedCode != null &&
                              lastScannedLabel != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.82),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    autoIncrementOnScan
                                        ? Icons.check_circle_rounded
                                        : Icons.qr_code_2_rounded,
                                    size: 18,
                                    color: autoIncrementOnScan
                                        ? AppColors.secondary
                                        : AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          lastScannedLabel!,
                                          style: AppTextStyles.caption.copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          lastScannedCode!,
                                          style: AppTextStyles.small.copyWith(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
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
                eyebrow.toUpperCase(),
                style: AppTextStyles.small.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(title, style: AppTextStyles.heading3),
              const SizedBox(height: 6),
              Text(subtitle, style: AppTextStyles.bodySecondary),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

class _TinyBadge extends StatelessWidget {
  const _TinyBadge({required this.label, required this.color});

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
        label,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SignalPill extends StatelessWidget {
  const _SignalPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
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

class _CountLineCard extends StatelessWidget {
  const _CountLineCard({
    required this.line,
    this.isHighlighted = false,
    required this.onIncrease,
    required this.onDecrease,
  });

  final StockCountLine line;
  final bool isHighlighted;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  Color get _tone {
    if (!line.hasVariance) return AppColors.primary;
    return line.variance > 0 ? AppColors.secondary : AppColors.statusCancelled;
  }

  String get _varianceLabel =>
      line.variance > 0 ? '+${line.variance}' : '${line.variance}';

  String get _skuCode {
    final pieces = line.sku.split('-');
    return pieces.isEmpty ? line.sku : pieces.last;
  }

  @override
  Widget build(BuildContext context) {
    final progress = line.expectedQty == 0
        ? 0.0
        : (line.countedQty / line.expectedQty).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isHighlighted ? _tone : _tone.withValues(alpha: 0.12),
          width: isHighlighted ? 1.6 : 1,
        ),
        boxShadow: [
          if (isHighlighted)
            BoxShadow(
              color: _tone.withValues(alpha: 0.18),
              blurRadius: 30,
              offset: const Offset(0, 16),
            ),
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _tone.withValues(alpha: 0.18),
                      _tone.withValues(alpha: 0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _skuCode,
                      style: AppTextStyles.heading3.copyWith(
                        color: _tone,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.t('SKU'),
                      style: AppTextStyles.small.copyWith(
                        color: _tone.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isHighlighted) ...[
                      _SignalPill(
                        icon: Icons.center_focus_strong_rounded,
                        label: AppStrings.t('Son okutma'),
                        color: _tone,
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            line.productName,
                            style: AppTextStyles.heading3.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _TinyBadge(
                          label: line.hasVariance
                              ? AppStrings.t('Fark $_varianceLabel')
                              : AppStrings.t('Dengede'),
                          color: _tone,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _LineTag(
                          icon: Icons.qr_code_2_rounded,
                          label: line.sku,
                        ),
                        if ((line.barcode ?? '').isNotEmpty)
                          _LineTag(
                            icon: Icons.qr_code_scanner_rounded,
                            label: line.barcode!,
                          ),
                        _LineTag(
                          icon: Icons.grid_view_rounded,
                          label: line.location.isEmpty
                              ? AppStrings.t('Lokasyon bekleniyor')
                              : line.location,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _LineMetric(
                  label: AppStrings.t('Beklenen'),
                  value: '${line.expectedQty}',
                ),
              ),
              Expanded(
                child: _LineMetric(
                  label: AppStrings.t('Sayım'),
                  value: '${line.countedQty}',
                ),
              ),
              Expanded(
                child: _LineMetric(
                  label: AppStrings.t('Varyans'),
                  value: _varianceLabel,
                  valueColor: _tone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      AppStrings.t('Sayım ilerlemesi'),
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(progress * 100).round()}%',
                      style: AppTextStyles.caption.copyWith(
                        color: _tone,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: _tone.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(_tone),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppStrings.t('Adet ayarı'),
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    _StepperBar(
                      value: line.countedQty,
                      tone: _tone,
                      onDecrease: line.countedQty == 0 ? null : onDecrease,
                      onIncrease: onIncrease,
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

class _LineTag extends StatelessWidget {
  const _LineTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LineMetric extends StatelessWidget {
  const _LineMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTextStyles.subtitle.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _StepperBar extends StatelessWidget {
  const _StepperBar({
    required this.value,
    required this.tone,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int value;
  final Color tone;
  final VoidCallback? onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tone.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: Icons.remove_rounded,
            tone: tone,
            onTap: onDecrease,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              '$value',
              style: AppTextStyles.subtitle.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add_rounded,
            tone: tone,
            onTap: onIncrease,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.tone, this.onTap});

  final IconData icon;
  final Color tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Ink(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: enabled
              ? tone.withValues(alpha: 0.12)
              : AppColors.border.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? tone : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({
    required this.isSaving,
    required this.isCompleted,
    required this.variance,
    required this.onPressed,
  });

  final bool isSaving;
  final bool isCompleted;
  final int variance;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tone = isCompleted
        ? AppColors.secondary
        : variance == 0
        ? AppColors.primary
        : variance > 0
        ? AppColors.secondary
        : AppColors.statusCancelled;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    isCompleted ? Icons.verified_rounded : Icons.tune_rounded,
                    size: 18,
                    color: tone,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isCompleted
                          ? AppStrings.t('Bu sayım mutabık hale getirildi.')
                          : AppStrings.t(
                              'Varyans ${variance > 0 ? '+$variance' : '$variance'} olarak izleniyor.',
                            ),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [tone.withValues(alpha: 0.96), tone],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: tone.withValues(alpha: 0.26),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: SizedBox(
                  height: 58,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.transparent,
                      disabledForegroundColor: Colors.white.withValues(
                        alpha: 0.82,
                      ),
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.save_outlined,
                          ),
                    label: Text(
                      AppStrings.t(
                        isSaving
                            ? 'Kaydediliyor...'
                            : isCompleted
                            ? 'Sayım tamamlandı'
                            : 'Sayımı kaydet',
                      ),
                      style: AppTextStyles.subtitle.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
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

class _InlineErrorCard extends StatelessWidget {
  const _InlineErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFB91C1C),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.body.copyWith(
                color: const Color(0xFF991B1B),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(icon, size: 30, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _CountLoadingCard extends StatelessWidget {
  const _CountLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t('Sayım yüzeyi hazırlanıyor'),
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Aktif depo sayımı, raf kalemleri ve fark sinyalleri yükleniyor.',
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}
