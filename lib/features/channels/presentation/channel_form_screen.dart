import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/channels/application/channels_controller.dart';
import 'package:marketplace_ops/features/channels/infrastructure/models/channel.dart';
import 'package:marketplace_ops/features/channels/infrastructure/models/channel_status.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class ChannelFormScreen extends ConsumerStatefulWidget {
  const ChannelFormScreen({super.key, this.initialChannel});

  final Channel? initialChannel;

  bool get isEdit => initialChannel != null;

  @override
  ConsumerState<ChannelFormScreen> createState() => _ChannelFormScreenState();
}

class _ChannelFormScreenState extends ConsumerState<ChannelFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _typeCtrl;

  late ChannelStatus _status;
  late bool _isActive;
  bool _isSaving = false;

  static const _typeSuggestions = [
    'marketplace',
    'quick-commerce',
    'retail',
    'b2b',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialChannel?.name ?? '');
    _typeCtrl = TextEditingController(
      text: widget.initialChannel?.type ?? 'marketplace',
    );
    _status = widget.initialChannel?.status ?? ChannelStatus.disconnected;
    _isActive = widget.initialChannel?.isActive ?? true;

    _nameCtrl.addListener(_refreshPreview);
    _typeCtrl.addListener(_refreshPreview);
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_refreshPreview);
    _typeCtrl.removeListener(_refreshPreview);
    _nameCtrl.dispose();
    _typeCtrl.dispose();
    super.dispose();
  }

  void _refreshPreview() {
    if (mounted) setState(() {});
  }

  Color get _channelColor {
    final name = _nameCtrl.text.trim().toLowerCase();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final controller = ref.read(channelsControllerProvider.notifier);
    final ok = widget.isEdit
        ? await controller.updateChannel(
            id: widget.initialChannel!.id,
            name: _nameCtrl.text.trim(),
            type: _typeCtrl.text.trim(),
            status: _status,
            isActive: _isActive,
          )
        : await controller.addChannel(
            name: _nameCtrl.text.trim(),
            type: _typeCtrl.text.trim(),
            status: _status,
            isActive: _isActive,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }

    final state = ref.read(channelsControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t(
            state.errorMessage ??
                (widget.isEdit ? 'Kanal güncellenemedi' : 'Kanal eklenemedi'),
          ),
        ),
        backgroundColor: AppColors.statusCancelled,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageChannels)) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: AccessDeniedState(
          title: AppStrings.t('Kanal yönetimi kapalı'),
          description: AppPermission.manageChannels.deniedDescription,
        ),
      );
    }

    final color = _channelColor;
    final title = widget.isEdit ? 'Kanalı düzenle' : 'Yeni kanal';
    final subtitle = widget.isEdit
        ? 'Kanal kaydını güncelle ve operasyon durumunu doğrula.'
        : 'Yeni satış kanalını sisteme ekle ve başlangıç durumunu ayarla.';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: _BottomBar(
        isSaving: _isSaving,
        color: color,
        label: widget.isEdit ? 'Değişiklikleri kaydet' : 'Kanalı oluştur',
        onTap: _submit,
      ),
      body: Form(
        key: _formKey,
        child: DecoratedBox(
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
                top: -120,
                right: -70,
                child: _BackgroundOrb(
                  size: 250,
                  colors: [
                    color.withValues(alpha: 0.22),
                    color.withValues(alpha: 0),
                  ],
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
              SafeArea(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 130),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed([
                          _TopBar(
                            title: title,
                            subtitle: subtitle,
                            onBack: () => Navigator.of(context).maybePop(),
                          ),
                          const SizedBox(height: 20),
                          _PreviewHero(
                            color: color,
                            name: _nameCtrl.text.trim().isEmpty
                                ? AppStrings.t('Kanal adı girilmedi')
                                : _nameCtrl.text.trim(),
                            type: _typeCtrl.text.trim().isEmpty
                                ? AppStrings.t('Kanal tipi bekleniyor')
                                : _typeCtrl.text.trim(),
                            status: _status,
                            isActive: _isActive,
                            statusColor: _statusColor(_status),
                            statusIcon: _statusIcon(_status),
                          ),
                          const SizedBox(height: 24),
                          _SectionHeader(
                            eyebrow: 'KAYIT TASARIMI',
                            title: 'Kanal kimliği',
                            subtitle:
                                'Yalnızca gerçek kanal kayıt alanları düzenlenir; sahte entegrasyon verisi üretilmez.',
                          ),
                          const SizedBox(height: 14),
                          _SectionCard(
                            title: 'Temel bilgiler',
                            icon: Icons.badge_rounded,
                            color: color,
                            child: Column(
                              children: [
                                _InputField(
                                  controller: _nameCtrl,
                                  label: 'Kanal adı',
                                  hintText: AppStrings.t(
                                    'Örn: Trendyol / Amazon / Hepsiburada',
                                  ),
                                  icon: Icons.storefront_rounded,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return AppStrings.t('Kanal adı gerekli');
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                _InputField(
                                  controller: _typeCtrl,
                                  label: 'Kanal tipi',
                                  hintText: AppStrings.t(
                                    'Örn: marketplace, retail, b2b',
                                  ),
                                  icon: Icons.category_rounded,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return AppStrings.t('Kanal tipi gerekli');
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    AppStrings.t('Hızlı seçim'),
                                    style: AppTextStyles.caption.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: _typeSuggestions
                                      .map(
                                        (type) => _SuggestionChip(
                                          label: type,
                                          isSelected:
                                              _typeCtrl.text
                                                  .trim()
                                                  .toLowerCase() ==
                                              type,
                                          color: color,
                                          onTap: () {
                                            _typeCtrl.text = type;
                                            _typeCtrl.selection =
                                                TextSelection.collapsed(
                                                  offset: _typeCtrl.text.length,
                                                );
                                          },
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _SectionCard(
                            title: 'Bağlantı durumu',
                            icon: Icons.hub_rounded,
                            color: _statusColor(_status),
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: ChannelStatus.values
                                  .map(
                                    (status) => _StatusOption(
                                      label: status.displayName,
                                      icon: _statusIcon(status),
                                      color: _statusColor(status),
                                      isSelected: _status == status,
                                      onTap: () =>
                                          setState(() => _status = status),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _SectionCard(
                            title: 'Aktivasyon',
                            icon: _isActive
                                ? Icons.toggle_on_rounded
                                : Icons.toggle_off_rounded,
                            color: _isActive
                                ? AppColors.secondary
                                : AppColors.textSecondary,
                            child: _ActiveSwitchCard(
                              isActive: _isActive,
                              onChanged: (value) =>
                                  setState(() => _isActive = value),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _SectionCard(
                            title: 'Veri notu',
                            icon: Icons.verified_user_rounded,
                            color: AppColors.primary,
                            child: Text(
                              AppStrings.t(
                                'API anahtarı, secret veya sağlayıcı bazlı gizli alanlar bu formda tutulmaz. Bu ekran yalnızca uygulama içindeki kanal kaydını yönetir.',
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
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: Colors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(18),
            child: const SizedBox(
              width: 52,
              height: 52,
              child: Icon(Icons.arrow_back_rounded),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t(title),
                style: AppTextStyles.heading1.copyWith(fontSize: 30),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t(subtitle),
                style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PreviewHero extends StatelessWidget {
  const _PreviewHero({
    required this.color,
    required this.name,
    required this.type,
    required this.status,
    required this.isActive,
    required this.statusColor,
    required this.statusIcon,
  });

  final Color color;
  final String name;
  final String type;
  final ChannelStatus status;
  final bool isActive;
  final Color statusColor;
  final IconData statusIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withValues(alpha: 0.82)],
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
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    name.characters.first.toUpperCase(),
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
                        _PreviewPill(
                          icon: statusIcon,
                          label: status.displayName,
                          background: Colors.white,
                          textColor: statusColor,
                        ),
                        _PreviewPill(
                          icon: isActive
                              ? Icons.bolt_rounded
                              : Icons.pause_circle_outline_rounded,
                          label: isActive ? 'Aktif' : 'Pasif',
                          background: Colors.white.withValues(alpha: 0.14),
                          textColor: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      name,
                      style: AppTextStyles.heading1.copyWith(
                        color: Colors.white,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      type,
                      style: AppTextStyles.body.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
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

class _PreviewPill extends StatelessWidget {
  const _PreviewPill({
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
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final IconData icon;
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

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    required this.hintText,
    required this.icon,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final IconData icon;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: Icon(icon),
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
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? color : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: isSelected ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusOption extends StatelessWidget {
  const _StatusOption({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? color.withValues(alpha: 0.08)
          : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 150,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? color : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppStrings.t(label),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textPrimary,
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

class _ActiveSwitchCard extends StatelessWidget {
  const _ActiveSwitchCard({required this.isActive, required this.onChanged});

  final bool isActive;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.secondary.withValues(alpha: 0.08)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? AppColors.secondary.withValues(alpha: 0.16)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.secondary.withValues(alpha: 0.12)
                  : AppColors.textSecondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isActive
                  ? Icons.bolt_rounded
                  : Icons.pause_circle_outline_rounded,
              color: isActive ? AppColors.secondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isActive ? 'Kanal aktif' : 'Kanal pasif',
                  style: AppTextStyles.subtitle.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isActive
                      ? 'Kanal liste ve senkron akışına dahil edilir.'
                      : 'Kanal kayıtlı kalır ancak aktif operasyon listesine girmez.',
                  style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
          Switch(
            value: isActive,
            onChanged: onChanged,
            activeThumbColor: AppColors.secondary,
            activeTrackColor: AppColors.secondary.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.isSaving,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final bool isSaving;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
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
              onPressed: isSaving ? null : onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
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
                  : const Icon(Icons.save_rounded),
              label: Text(isSaving ? 'Kaydediliyor...' : label),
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
