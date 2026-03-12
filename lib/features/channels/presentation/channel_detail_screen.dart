import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/channels/application/channels_controller.dart';
import 'package:marketplace_ops/features/channels/infrastructure/models/channel.dart';
import 'package:marketplace_ops/features/channels/infrastructure/models/channel_status.dart';
import 'package:marketplace_ops/features/channels/presentation/channel_form_screen.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class ChannelDetailScreen extends ConsumerStatefulWidget {
  const ChannelDetailScreen({super.key, required this.channel});

  final Channel channel;

  @override
  ConsumerState<ChannelDetailScreen> createState() =>
      _ChannelDetailScreenState();
}

class _ChannelDetailScreenState extends ConsumerState<ChannelDetailScreen> {
  DateFormat get _dateFormat =>
      DateFormat('dd MMM yyyy, HH:mm', AppStrings.dateLocale);

  late Channel _channel;
  bool _isTesting = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _channel = widget.channel;
  }

  Color get _channelColor {
    final name = _channel.name.toLowerCase();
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

  Channel? _findCurrentChannelFromState() {
    for (final channel in ref.read(channelsControllerProvider).channels) {
      if (channel.id == _channel.id) return channel;
    }
    return null;
  }

  Future<void> _onTestConnection() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageChannels)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageChannels,
      );
      return;
    }

    setState(() => _isTesting = true);
    final ok = await ref
        .read(channelsControllerProvider.notifier)
        .testConnection(_channel.id);

    if (!mounted) return;
    setState(() => _isTesting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t(ok ? 'Bağlantı başarılı' : 'Bağlantı testi başarısız'),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppColors.secondary : AppColors.statusCancelled,
      ),
    );
  }

  Future<void> _onEditChannel() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageChannels)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageChannels,
      );
      return;
    }

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ChannelFormScreen(initialChannel: _channel),
      ),
    );

    if (!mounted || updated != true) return;

    await ref.read(channelsControllerProvider.notifier).loadChannels();
    if (!mounted) return;

    final nextChannel = _findCurrentChannelFromState();
    if (nextChannel != null) {
      setState(() {
        _channel = nextChannel;
        _hasChanges = true;
      });
    }
  }

  Future<void> _onDeleteChannel() async {
    final authState = ref.read(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageChannels)) {
      showPermissionDeniedSnackBar(
        context,
        permission: AppPermission.manageChannels,
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(AppStrings.t('Kanalı sil')),
          content: Text(
            AppStrings.t(
              '${_channel.name} entegrasyonunu kaldırmak istediğine emin misin?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(AppStrings.t('Vazgeç')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.statusCancelled,
              ),
              child: Text(AppStrings.t('Sil')),
            ),
          ],
        );
      },
    );

    if (!mounted || confirm != true) return;

    final ok = await ref
        .read(channelsControllerProvider.notifier)
        .deleteChannel(_channel.id);
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop('deleted');
      return;
    }

    final state = ref.read(channelsControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t(state.errorMessage ?? 'Kanal silinemedi')),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.statusCancelled,
      ),
    );
  }

  Future<void> _showOptionsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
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
                  AppStrings.t('Kanal aksiyonları'),
                  style: AppTextStyles.heading2.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.t(
                    'Bu ekranda gerçek veri akışını bozmayacak işlemler sunulur.',
                  ),
                  style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                ),
                const SizedBox(height: 18),
                _SheetAction(
                  icon: Icons.edit_rounded,
                  label: 'Kanalı düzenle',
                  color: _channelColor,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _onEditChannel();
                  },
                ),
                const SizedBox(height: 10),
                _SheetAction(
                  icon: Icons.delete_outline_rounded,
                  label: 'Kanalı sil',
                  color: AppColors.statusCancelled,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _onDeleteChannel();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _lastSyncLabel() {
    if (_channel.lastSyncAt == null) {
      return AppStrings.t('Henüz senkron yapılmadı');
    }
    return _dateFormat.format(_channel.lastSyncAt!);
  }

  String _freshnessLabel() {
    if (_channel.lastSyncAt == null) return AppStrings.t('Senkron bekleniyor');
    final diff = DateTime.now().difference(_channel.lastSyncAt!);
    if (diff.inHours < 1) return AppStrings.t('Az önce');
    if (diff.inHours < 24) return AppStrings.t('${diff.inHours} saat önce');
    return AppStrings.t('${diff.inDays} gün önce');
  }

  String _statusNarrative() {
    switch (_channel.status) {
      case ChannelStatus.connected:
        return AppStrings.t(
          'Kanal canlı ve operasyon akışına dahil. Sipariş ve stok senkronu sağlıklı görünüyor.',
        );
      case ChannelStatus.syncing:
        return AppStrings.t(
          'Veri alışverişi sürüyor. Yoğun senkron döneminde kısa süreli gecikmeler görülebilir.',
        );
      case ChannelStatus.error:
        return AppStrings.t(
          'Bağlantı hata durumunda. Sipariş ve stok doğruluğu için hızlı müdahale gerekli.',
        );
      case ChannelStatus.disconnected:
        return AppStrings.t(
          'Kanal devre dışı. Senkron akışı durmuş durumda ve yeni veri çekilmiyor.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(_channel.status);
    final statusIcon = _statusIcon(_channel.status);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: _BottomActions(
        isTesting: _isTesting,
        color: _channelColor,
        onTestTap: _onTestConnection,
        onEditTap: _onEditChannel,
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
                  _channelColor.withValues(alpha: 0.24),
                  _channelColor.withValues(alpha: 0),
                ],
              ),
            ),
            const Positioned(
              top: 260,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x2210B981), Color(0x0010B981)],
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
                          onBack: () => Navigator.of(
                            context,
                          ).pop(_hasChanges ? 'updated' : null),
                          onEdit: _onEditChannel,
                          onMore: _showOptionsSheet,
                        ),
                        const SizedBox(height: 18),
                        _HeroCard(
                          channel: _channel,
                          color: _channelColor,
                          statusColor: statusColor,
                          statusIcon: statusIcon,
                          syncLabel: _lastSyncLabel(),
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
                                    label: 'Durum',
                                    value: _channel.status.displayName,
                                    icon: statusIcon,
                                    color: statusColor,
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    label: 'Aktiflik',
                                    value: _channel.isActive
                                        ? 'Aktif'
                                        : 'Pasif',
                                    icon: _channel.isActive
                                        ? Icons.bolt_rounded
                                        : Icons.pause_circle_outline_rounded,
                                    color: _channel.isActive
                                        ? AppColors.secondary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    label: 'Canlılık',
                                    value: _freshnessLabel(),
                                    icon: Icons.timer_outlined,
                                    color: AppColors.primary,
                                  ),
                                ),
                                SizedBox(
                                  width: tileWidth,
                                  child: _MetricCard(
                                    label: 'Model',
                                    value: _channel.type,
                                    icon: Icons.category_rounded,
                                    color: _channelColor,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        const _SectionHeader(
                          eyebrow: 'ENTEGRASYON DOSYASI',
                          title: 'Kanal profili',
                          subtitle:
                              'Gerçek kanal kaydı, durum ve senkron zamanı bu yüzeyde toplanır.',
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          title: 'Temel bilgiler',
                          color: _channelColor,
                          icon: Icons.badge_rounded,
                          child: Column(
                            children: [
                              _InfoRow(
                                icon: Icons.storefront_rounded,
                                label: 'Kanal adı',
                                value: _channel.name,
                              ),
                              const Divider(height: 28),
                              _InfoRow(
                                icon: Icons.category_outlined,
                                label: 'Kanal tipi',
                                value: _channel.type,
                              ),
                              const Divider(height: 28),
                              _InfoRow(
                                icon: Icons.tag_rounded,
                                label: 'Kanal ID',
                                value: _channel.id,
                              ),
                              const Divider(height: 28),
                              _InfoRow(
                                icon: Icons.sync_rounded,
                                label: 'Son senkron',
                                value: _lastSyncLabel(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          title: 'Operasyon notu',
                          color: statusColor,
                          icon: Icons.radar_rounded,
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
                                    icon: Icons.link_rounded,
                                    label: 'Bağlantı testi',
                                    color: _channelColor,
                                    onTap: _onTestConnection,
                                  ),
                                  _ActionPill(
                                    icon: Icons.edit_rounded,
                                    label: 'Kanalı düzenle',
                                    color: AppColors.primary,
                                    onTap: _onEditChannel,
                                  ),
                                  _ActionPill(
                                    icon: Icons.delete_outline_rounded,
                                    label: 'Kanalı sil',
                                    color: AppColors.statusCancelled,
                                    onTap: _onDeleteChannel,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          title: 'Veri doğruluğu notu',
                          color: AppColors.primary,
                          icon: Icons.verified_user_rounded,
                          child: Text(
                            AppStrings.t(
                              'Bu ekran yalnızca uygulamadaki kanal kaydını yönetir. API anahtarları ve sağlayıcı bazlı gizli bilgiler burada sahte olarak tutulmaz; gerçek entegrasyon katmanında yönetilir.',
                            ),
                            style: AppTextStyles.body,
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
  const _TopBar({
    required this.onBack,
    required this.onEdit,
    required this.onMore,
  });

  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TopButton(icon: Icons.arrow_back_rounded, onTap: onBack),
        const Spacer(),
        _TopButton(icon: Icons.edit_rounded, onTap: onEdit),
        const SizedBox(width: 10),
        _TopButton(icon: Icons.more_horiz_rounded, onTap: onMore),
      ],
    );
  }
}

class _TopButton extends StatelessWidget {
  const _TopButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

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
          child: Icon(icon, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.channel,
    required this.color,
    required this.statusColor,
    required this.statusIcon,
    required this.syncLabel,
  });

  final Channel channel;
  final Color color;
  final Color statusColor;
  final IconData statusIcon;
  final String syncLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withValues(alpha: 0.8)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: AppShadows.gradient(color),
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
                child: Center(
                  child: Text(
                    channel.name.characters.first.toUpperCase(),
                    style: AppTextStyles.heading1.copyWith(color: Colors.white),
                  ),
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
                          label: channel.status.displayName,
                          background: Colors.white,
                          textColor: statusColor,
                        ),
                        _HeroPill(
                          icon: channel.isActive
                              ? Icons.bolt_rounded
                              : Icons.pause_circle_outline_rounded,
                          label: channel.isActive ? 'Aktif' : 'Pasif',
                          background: Colors.white.withValues(alpha: 0.14),
                          textColor: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      channel.name,
                      style: AppTextStyles.heading1.copyWith(
                        color: Colors.white,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      channel.type,
                      style: AppTextStyles.body.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(
              children: [
                const Icon(Icons.sync_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    syncLabel,
                    style: AppTextStyles.body.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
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
    required this.background,
    required this.textColor,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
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
    required this.icon,
    required this.child,
  });

  final String title;
  final Color color;
  final IconData icon;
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
                child: Icon(icon, color: color),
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
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                AppStrings.t(label),
                style: AppTextStyles.caption.copyWith(
                  color: color,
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

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.isTesting,
    required this.color,
    required this.onTestTap,
    required this.onEditTap,
  });

  final bool isTesting;
  final Color color;
  final VoidCallback onTestTap;
  final VoidCallback onEditTap;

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
                  onPressed: isTesting ? null : onTestTap,
                  icon: isTesting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.link_rounded),
                  label: Text(isTesting ? 'Test ediliyor' : 'Bağlantı testi'),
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
                    colors: [color, color.withValues(alpha: 0.82)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppShadows.gradient(color),
                ),
                child: SizedBox(
                  height: 58,
                  child: ElevatedButton.icon(
                    onPressed: onEditTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    icon: const Icon(Icons.edit_rounded),
                    label: Text(AppStrings.t('Kanalı düzenle')),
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

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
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
                  AppStrings.t(label),
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color),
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
