import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/channels/application/channels_controller.dart';
import 'package:marketplace_ops/features/channels/infrastructure/models/channel.dart';
import 'package:marketplace_ops/features/channels/infrastructure/models/channel_status.dart';
import 'package:marketplace_ops/features/channels/presentation/channel_detail_screen.dart';
import 'package:marketplace_ops/features/channels/presentation/channel_form_screen.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class ChannelsListScreen extends ConsumerStatefulWidget {
  const ChannelsListScreen({super.key});

  @override
  ConsumerState<ChannelsListScreen> createState() => _ChannelsListScreenState();
}

class _ChannelsListScreenState extends ConsumerState<ChannelsListScreen> {
  final _searchController = TextEditingController();
  DateFormat get _dateFormat =>
      DateFormat('dd MMM, HH:mm', AppStrings.dateLocale);

  String _searchQuery = '';
  ChannelStatus? _selectedStatus;
  bool _showActiveOnly = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(channelsControllerProvider.notifier).loadChannels();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _channelColor(String channelName) {
    final name = channelName.toLowerCase();
    if (name.contains('trendyol')) return AppColors.channelTrendyol;
    if (name.contains('hepsiburada')) return AppColors.channelHepsiburada;
    if (name.contains('amazon')) return AppColors.channelAmazon;
    if (name.contains('n11')) return AppColors.channelN11;
    return AppColors.primary;
  }

  Color _statusColor(ChannelStatus status) {
    switch (status) {
      case ChannelStatus.connected:
        return AppColors.statusDelivered;
      case ChannelStatus.syncing:
        return AppColors.statusShipping;
      case ChannelStatus.error:
        return AppColors.statusCancelled;
      case ChannelStatus.disconnected:
        return AppColors.textSecondary;
    }
  }

  IconData _statusIcon(ChannelStatus status) {
    switch (status) {
      case ChannelStatus.connected:
        return Icons.check_circle_rounded;
      case ChannelStatus.syncing:
        return Icons.sync_rounded;
      case ChannelStatus.error:
        return Icons.error_rounded;
      case ChannelStatus.disconnected:
        return Icons.link_off_rounded;
    }
  }

  Future<void> _refresh() {
    return ref.read(channelsControllerProvider.notifier).loadChannels();
  }

  List<Channel> _filteredChannels(List<Channel> channels) {
    var result = channels;

    if (_searchQuery.trim().isNotEmpty) {
      final needle = _searchQuery.trim().toLowerCase();
      result = result
          .where((channel) {
            return channel.name.toLowerCase().contains(needle) ||
                channel.type.toLowerCase().contains(needle) ||
                channel.status.displayName.toLowerCase().contains(needle);
          })
          .toList(growable: false);
    }

    if (_selectedStatus != null) {
      result = result
          .where((channel) => channel.status == _selectedStatus)
          .toList(growable: false);
    }

    if (_showActiveOnly) {
      result = result
          .where((channel) => channel.isActive)
          .toList(growable: false);
    }

    return result;
  }

  Future<void> _openCreateChannel() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageChannels)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageChannels,
      );
      return;
    }

    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const ChannelFormScreen()));

    if (!mounted || created != true) return;

    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t('Kanal eklendi')),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openChannel(Channel channel) async {
    final action = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => ChannelDetailScreen(channel: channel)),
    );

    if (!mounted) return;
    await _refresh();
    if (!mounted || action == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t(
            action == 'deleted' ? 'Kanal silindi' : 'Kanal güncellendi',
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final canManageChannels = authState.hasPermission(
      AppPermission.manageChannels,
    );
    final state = ref.watch(channelsControllerProvider);
    final channels = state.channels;
    final filteredChannels = _filteredChannels(channels);
    final stats = _ChannelStats.from(channels);

    if (state.isLoading && channels.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5F7FA),
        body: SafeArea(child: _LoadingState()),
      );
    }

    if (state.errorMessage != null && channels.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: SafeArea(
          child: _ErrorState(message: state.errorMessage!, onRetry: _refresh),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      floatingActionButton: canManageChannels
          ? FloatingActionButton.extended(
              onPressed: _openCreateChannel,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_business_rounded),
              label: Text(
                AppStrings.t('Kanal ekle'),
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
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
              top: -120,
              right: -70,
              child: _BackgroundOrb(
                size: 250,
                colors: [Color(0x332563EB), Color(0x002563EB)],
              ),
            ),
            const Positioned(
              top: 240,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x2210B981), Color(0x0010B981)],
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
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed([
                          _TopBar(
                            onRefresh: _refresh,
                            isRefreshing:
                                state.isLoading && channels.isNotEmpty,
                            onAddTap: canManageChannels
                                ? _openCreateChannel
                                : null,
                          ),
                          const SizedBox(height: 20),
                          _HeroCard(stats: stats),
                          if (state.errorMessage != null &&
                              channels.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _InlineIssueBanner(
                              message:
                                  'Son yenilemede entegrasyonların bir kısmı alınamadı. Mevcut kanal listesi gösteriliyor.',
                              onRetry: _refresh,
                            ),
                          ],
                          const SizedBox(height: 20),
                          _SignalStrip(stats: stats),
                          const SizedBox(height: 22),
                          _SearchPanel(
                            controller: _searchController,
                            searchQuery: _searchQuery,
                            onChanged: (value) =>
                                setState(() => _searchQuery = value),
                            onClear: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                          const SizedBox(height: 14),
                          _FilterRow(
                            selectedStatus: _selectedStatus,
                            showActiveOnly: _showActiveOnly,
                            stats: stats,
                            onSelectAll: () {
                              setState(() {
                                _selectedStatus = null;
                                _showActiveOnly = false;
                              });
                            },
                            onSelectStatus: (status) {
                              setState(() {
                                _selectedStatus = status;
                                _showActiveOnly = false;
                              });
                            },
                            onToggleActiveOnly: () {
                              setState(() {
                                _showActiveOnly = !_showActiveOnly;
                                _selectedStatus = null;
                              });
                            },
                          ),
                          const SizedBox(height: 24),
                          const _SectionHeader(
                            eyebrow: 'ENTEGRASYON AĞI',
                            title: 'Kanal görünümü',
                            subtitle:
                                'Durum, son senkron, bağlantı tipi ve aktiflik bilgisi aynı kartta görünür.',
                          ),
                          const SizedBox(height: 14),
                          if (filteredChannels.isEmpty)
                            const _EmptyState()
                          else
                            ...filteredChannels.map(
                              (channel) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _ChannelCard(
                                  channel: channel,
                                  channelColor: _channelColor(channel.name),
                                  statusColor: _statusColor(channel.status),
                                  statusIcon: _statusIcon(channel.status),
                                  dateFormat: _dateFormat,
                                  onTap: () => _openChannel(channel),
                                ),
                              ),
                            ),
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
}

class _ChannelStats {
  const _ChannelStats({
    required this.total,
    required this.connected,
    required this.syncing,
    required this.issueCount,
    required this.activeCount,
    required this.staleCount,
  });

  final int total;
  final int connected;
  final int syncing;
  final int issueCount;
  final int activeCount;
  final int staleCount;

  factory _ChannelStats.from(List<Channel> channels) {
    final now = DateTime.now();
    return _ChannelStats(
      total: channels.length,
      connected: channels
          .where((c) => c.status == ChannelStatus.connected)
          .length,
      syncing: channels.where((c) => c.status == ChannelStatus.syncing).length,
      issueCount: channels
          .where(
            (c) =>
                c.status == ChannelStatus.error ||
                c.status == ChannelStatus.disconnected,
          )
          .length,
      activeCount: channels.where((c) => c.isActive).length,
      staleCount: channels
          .where(
            (c) =>
                c.lastSyncAt == null ||
                now.difference(c.lastSyncAt!).inHours >= 24,
          )
          .length,
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onRefresh,
    required this.isRefreshing,
    required this.onAddTap,
  });

  final Future<void> Function() onRefresh;
  final bool isRefreshing;
  final VoidCallback? onAddTap;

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
                AppStrings.t('Satış Kanalları'),
                style: AppTextStyles.heading1.copyWith(fontSize: 32),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t(
                  'Entegrasyonların sağlığını izle, filtrele ve aksiyona dönüştür.',
                ),
                style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _TopButton(
          icon: isRefreshing ? Icons.autorenew_rounded : Icons.refresh_rounded,
          onTap: isRefreshing ? null : () => onRefresh(),
        ),
        const SizedBox(width: 10),
        _TopButton(icon: Icons.add_rounded, onTap: onAddTap),
      ],
    );
  }
}

class _TopButton extends StatelessWidget {
  const _TopButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.86),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Icon(
            icon,
            color: onTap == null ? AppColors.border : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.stats});

  final _ChannelStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2563EB), Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: AppShadows.gradient(AppColors.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroPill(icon: Icons.hub_rounded, label: '${stats.total} kanal'),
              _HeroPill(
                icon: Icons.shield_outlined,
                label: '${stats.connected} bağlı',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            AppStrings.t('Kanal merkezi'),
            style: AppTextStyles.heading1.copyWith(
              color: Colors.white,
              fontSize: 30,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Aktif bağlantılar, senkron baskısı ve entegrasyon riski tek akışta yönetilir.',
            ),
            style: AppTextStyles.body.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _HeroMetric(
                  label: 'Aktif',
                  value: '${stats.activeCount}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroMetric(label: 'Senkron', value: '${stats.syncing}'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroMetric(label: 'Risk', value: '${stats.issueCount}'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            AppStrings.t(label),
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
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTextStyles.heading2.copyWith(
              color: Colors.white,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
        ],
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.statusNew.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.statusNew.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.statusNew),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.t(message),
              style: AppTextStyles.body.copyWith(height: 1.4),
            ),
          ),
          TextButton(
            onPressed: () => onRetry(),
            child: Text(AppStrings.t('Yenile')),
          ),
        ],
      ),
    );
  }
}

class _SignalStrip extends StatelessWidget {
  const _SignalStrip({required this.stats});

  final _ChannelStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SignalCard(
            color: AppColors.secondary,
            icon: Icons.check_circle_rounded,
            title: 'Stabil',
            value: '${stats.connected} bağlı',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SignalCard(
            color: AppColors.statusShipping,
            icon: Icons.sync_rounded,
            title: 'Akışta',
            value: '${stats.syncing} senkron',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SignalCard(
            color: AppColors.statusCancelled,
            icon: Icons.priority_high_rounded,
            title: 'Risk',
            value: '${stats.staleCount} gecikmiş',
          ),
        ),
      ],
    );
  }
}

class _SignalCard extends StatelessWidget {
  const _SignalCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.value,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withValues(alpha: 0.1)),
        boxShadow: AppShadows.card(color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.t(title),
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.t(value),
            style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _SearchPanel extends StatelessWidget {
  const _SearchPanel({
    required this.controller,
    required this.searchQuery,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String searchQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppShadows.card(AppColors.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t('Arama ve filtreler'),
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.t('Kanal adı, tip veya bağlantı durumu ile arama yap.'),
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            onChanged: onChanged,
            style: AppTextStyles.body,
            decoration: InputDecoration(
              hintText: AppStrings.t('Örn: Trendyol, marketplace, hata'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.selectedStatus,
    required this.showActiveOnly,
    required this.stats,
    required this.onSelectAll,
    required this.onSelectStatus,
    required this.onToggleActiveOnly,
  });

  final ChannelStatus? selectedStatus;
  final bool showActiveOnly;
  final _ChannelStats stats;
  final VoidCallback onSelectAll;
  final ValueChanged<ChannelStatus> onSelectStatus;
  final VoidCallback onToggleActiveOnly;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(
            label: 'Tümü',
            count: stats.total,
            isSelected: selectedStatus == null && !showActiveOnly,
            color: AppColors.primary,
            onTap: onSelectAll,
          ),
          const SizedBox(width: 10),
          _FilterChip(
            label: 'Bağlı',
            count: stats.connected,
            isSelected: selectedStatus == ChannelStatus.connected,
            color: AppColors.secondary,
            onTap: () => onSelectStatus(ChannelStatus.connected),
          ),
          const SizedBox(width: 10),
          _FilterChip(
            label: 'Senkron',
            count: stats.syncing,
            isSelected: selectedStatus == ChannelStatus.syncing,
            color: AppColors.statusShipping,
            onTap: () => onSelectStatus(ChannelStatus.syncing),
          ),
          const SizedBox(width: 10),
          _FilterChip(
            label: 'Hata',
            count: stats.issueCount,
            isSelected: selectedStatus == ChannelStatus.error,
            color: AppColors.statusCancelled,
            onTap: () => onSelectStatus(ChannelStatus.error),
          ),
          const SizedBox(width: 10),
          _FilterChip(
            label: 'Aktif',
            count: stats.activeCount,
            isSelected: showActiveOnly,
            color: AppColors.statusDelivered,
            onTap: onToggleActiveOnly,
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? color : Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: isSelected ? color : AppColors.border),
            boxShadow: isSelected ? AppShadows.card(color) : null,
          ),
          child: Row(
            children: [
              Text(
                AppStrings.t(label),
                style: AppTextStyles.body.copyWith(
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.18)
                      : color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  AppStrings.t('$count'),
                  style: AppTextStyles.caption.copyWith(
                    color: isSelected ? Colors.white : color,
                    fontWeight: FontWeight.w800,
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

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({
    required this.channel,
    required this.channelColor,
    required this.statusColor,
    required this.statusIcon,
    required this.dateFormat,
    required this.onTap,
  });

  final Channel channel;
  final Color channelColor;
  final Color statusColor;
  final IconData statusIcon;
  final DateFormat dateFormat;
  final VoidCallback onTap;

  String _lastSyncLabel() {
    if (channel.lastSyncAt == null) {
      return AppStrings.t('Henüz senkron yapılmadı');
    }
    return dateFormat.format(channel.lastSyncAt!);
  }

  String _healthLabel() {
    switch (channel.status) {
      case ChannelStatus.connected:
        return AppStrings.t('Akış stabil');
      case ChannelStatus.syncing:
        return AppStrings.t('Senkron sürüyor');
      case ChannelStatus.error:
        return AppStrings.t('Müdahale gerekli');
      case ChannelStatus.disconnected:
        return AppStrings.t('Bağlantı kapalı');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: channelColor.withValues(alpha: 0.12)),
            boxShadow: AppShadows.card(channelColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          channelColor.withValues(alpha: 0.96),
                          channelColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        channel.name.characters.first.toUpperCase(),
                        style: AppTextStyles.heading2.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MiniPill(
                              icon: statusIcon,
                              label: channel.status.displayName,
                              color: statusColor,
                            ),
                            _MiniPill(
                              icon: channel.isActive
                                  ? Icons.bolt_rounded
                                  : Icons.pause_circle_outline_rounded,
                              label: channel.isActive ? 'Aktif' : 'Pasif',
                              color: channel.isActive
                                  ? AppColors.secondary
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          channel.name,
                          style: AppTextStyles.heading3.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          channel.type,
                          style: AppTextStyles.bodySecondary.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _InfoBlock(
                        label: 'Son senkron',
                        value: _lastSyncLabel(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoBlock(
                        label: 'Durum notu',
                        value: _healthLabel(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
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

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.t(label), style: AppTextStyles.caption),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(AppStrings.t('Kanallar yükleniyor...')),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 42,
              color: AppColors.statusCancelled,
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.t('Kanallar yüklenemedi'),
              style: AppTextStyles.heading3.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.t(message),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => onRetry(),
              child: Text(AppStrings.t('Tekrar dene')),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppShadows.card(AppColors.primary),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.hub_rounded,
              color: AppColors.primary,
              size: 34,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t('Uygun kanal bulunamadı'),
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Aramayı veya filtreleri temizleyip tüm entegrasyonları tekrar görüntüleyebilirsin.',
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
