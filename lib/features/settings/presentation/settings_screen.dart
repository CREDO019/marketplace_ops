import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/app_preferences.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/e_invoice_type.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/security_preferences.dart';
import 'package:marketplace_ops/features/settings/presentation/company_settings_screen.dart';
import 'package:marketplace_ops/features/settings/presentation/security_settings_screen.dart';
import 'package:marketplace_ops/features/settings/presentation/team_members_screen.dart';
import 'package:marketplace_ops/features/settings/presentation/theme_language_settings_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final controller = ref.read(settingsControllerProvider.notifier);
      await controller.loadCompanySettings();
      await controller.loadAppPreferences();
      await controller.loadSecurityPreferences();
    });
  }

  Future<void> _refreshAll() async {
    final controller = ref.read(settingsControllerProvider.notifier);
    await controller.loadCompanySettings(force: true);
    await controller.loadAppPreferences(force: true);
    await controller.loadSecurityPreferences(force: true);
  }

  Future<void> _openPage(Widget page) async {
    await Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          title: Text(AppStrings.t('Çıkış yap')),
          content: Text(
            AppStrings.t('Oturumu kapatmak istediğine eminsen devam et.'),
            style: AppTextStyles.body,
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
              child: Text(AppStrings.t('Çıkış yap')),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;

    await ref.read(authControllerProvider.notifier).logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final settingsState = ref.watch(settingsControllerProvider);

    final displayName = (authState.userName ?? '').trim().isNotEmpty
        ? authState.userName!.trim()
        : _nameFromEmail(authState.userEmail) ?? 'Kullanıcı';
    final displayEmail = (authState.userEmail ?? '').trim().isNotEmpty
        ? authState.userEmail!.trim()
        : 'E-posta bilgisi yok';
    final initials = displayName.characters.first.toUpperCase();
    final roleLabel = authState.role.displayName;
    final canManageCompany = authState.hasPermission(
      AppPermission.manageCompanySettings,
    );
    final canManageSecurity = authState.hasPermission(
      AppPermission.manageSecuritySettings,
    );
    final canManageTeam = authState.hasPermission(
      AppPermission.manageTeamMembers,
    );

    final company = settingsState.companySettings;
    final appPreferences =
        settingsState.appPreferences ?? AppPreferences.defaults();
    final security =
        settingsState.securityPreferences ?? SecurityPreferences.defaults();

    final companyLabel = (company?.companyName ?? '').trim().isNotEmpty
        ? company!.companyName
        : 'Firma ayarı eksik';
    final invoiceLabel = company == null
        ? 'Belge ayarı yok'
        : company.eInvoiceType.displayName;

    final liveSecurityScore = [
      security.biometricLock,
      security.autoLockOnBackground,
      true,
    ].where((value) => value).length;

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
              onRefresh: _refreshAll,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverSafeArea(
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed([
                          _TopBar(
                            isRefreshing: settingsState.isLoading,
                            onRefresh: _refreshAll,
                          ),
                          const SizedBox(height: 20),
                          _HeroCard(
                            displayName: displayName,
                            displayEmail: displayEmail,
                            initials: initials,
                            companyLabel: companyLabel,
                            roleLabel: roleLabel,
                            securityLabel: 'Canlı koruma $liveSecurityScore/3',
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: _SignalCard(
                                  color: AppColors.primary,
                                  icon: Icons.business_rounded,
                                  title: 'Firma',
                                  value: company == null ? 'Eksik' : 'Hazır',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _SignalCard(
                                  color: AppColors.secondary,
                                  icon: Icons.admin_panel_settings_rounded,
                                  title: 'Rol',
                                  value: roleLabel,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _SignalCard(
                                  color: AppColors.statusShipping,
                                  icon: Icons.language_rounded,
                                  title: 'Dil',
                                  value: _languageLabel(
                                    appPreferences.languageCode,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const _SectionHeader(
                            eyebrow: 'OPERASYON AYARLARI',
                            title: 'Kontrol merkezi',
                            subtitle:
                                'Firma, rol ve cihaz güvenliği tek merkezden yönetilir.',
                          ),
                          const SizedBox(height: 14),
                          _SettingsActionCard(
                            icon: Icons.apartment_rounded,
                            color: AppColors.primary,
                            title: 'Firma ayarları',
                            subtitle: companyLabel,
                            meta: canManageCompany
                                ? invoiceLabel
                                : 'Owner / Admin',
                            enabled: canManageCompany,
                            onTap: () =>
                                _openPage(const CompanySettingsScreen()),
                          ),
                          const SizedBox(height: 12),
                          _SettingsActionCard(
                            icon: Icons.language_rounded,
                            color: AppColors.statusShipping,
                            title: 'Dil',
                            subtitle:
                                '${_languageLabel(appPreferences.languageCode)} seçili',
                            meta: 'Açık tema sabit',
                            onTap: () =>
                                _openPage(const ThemeLanguageSettingsScreen()),
                          ),
                          const SizedBox(height: 12),
                          _SettingsActionCard(
                            icon: Icons.groups_rounded,
                            color: AppColors.primary,
                            title: 'Ekip ve roller',
                            subtitle:
                                'Uye daveti, rol atama ve bekleyen ekip kayitlari',
                            meta: canManageTeam ? 'Owner / Admin' : 'Kısıtlı',
                            enabled: canManageTeam,
                            onTap: () => _openPage(const TeamMembersScreen()),
                          ),
                          const SizedBox(height: 12),
                          _SettingsActionCard(
                            icon: Icons.security_rounded,
                            color: AppColors.statusCancelled,
                            title: 'Güvenlik',
                            subtitle: 'Biyometri, 2 adımlı doğrulama ve oturum',
                            meta: canManageSecurity
                                ? 'Canlı koruma $liveSecurityScore/3'
                                : 'Owner',
                            enabled: canManageSecurity,
                            onTap: () =>
                                _openPage(const SecuritySettingsScreen()),
                          ),
                          const SizedBox(height: 24),
                          const _SectionHeader(
                            eyebrow: 'SİSTEM NOTLARI',
                            title: 'Profil ve güven',
                            subtitle:
                                'Bu alan hesap oturumu ve cihaz tercihlerini özetler.',
                          ),
                          const SizedBox(height: 14),
                          _InsightSurface(
                            children: [
                              _InsightRow(
                                icon: Icons.badge_rounded,
                                label: 'Rol',
                                value: roleLabel,
                              ),
                              const Divider(height: 28),
                              _InsightRow(
                                icon: Icons.mail_outline_rounded,
                                label: 'Oturum e-postası',
                                value: displayEmail,
                              ),
                              const Divider(height: 28),
                              _InsightRow(
                                icon: Icons.receipt_long_rounded,
                                label: 'Belge kuralı',
                                value: invoiceLabel,
                              ),
                              const Divider(height: 28),
                              _InsightRow(
                                icon: Icons.schedule_rounded,
                                label: 'Oturum zaman aşımı',
                                value: security.sessionTimeout.displayName,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          _LogoutCard(onTap: _logout),
                          const SizedBox(height: 16),
                          Center(
                            child: Text(
                              AppStrings.t('Versiyon 1.0.0'),
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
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

  String _languageLabel(String code) {
    return AppStrings.languageLabel(code);
  }

  String? _nameFromEmail(String? email) {
    if (email == null || !email.contains('@')) return null;
    final local = email.split('@').first.trim();
    if (local.isEmpty) return null;
    return local
        .split(RegExp(r'[._-]+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.length > 1 ? part.substring(1) : ''}',
        )
        .join(' ');
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.isRefreshing, required this.onRefresh});

  final bool isRefreshing;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t('Ayarlar'),
                style: AppTextStyles.heading1.copyWith(fontSize: 32),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t(
                  'Uygulama, belge ve güvenlik tercihlerini merkezi olarak yönet.',
                ),
                style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _IconButton(
          icon: isRefreshing ? Icons.autorenew_rounded : Icons.refresh_rounded,
          onTap: isRefreshing ? null : () => onRefresh(),
        ),
      ],
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({required this.icon, this.onTap});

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
  const _HeroCard({
    required this.displayName,
    required this.displayEmail,
    required this.initials,
    required this.companyLabel,
    required this.roleLabel,
    required this.securityLabel,
  });

  final String displayName;
  final String displayEmail;
  final String initials;
  final String companyLabel;
  final String roleLabel;
  final String securityLabel;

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
          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: AppTextStyles.heading1.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: AppTextStyles.heading1.copyWith(
                        color: Colors.white,
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      displayEmail,
                      style: AppTextStyles.body.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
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
              _HeroPill(icon: Icons.business_rounded, label: companyLabel),
              _HeroPill(icon: Icons.verified_user_rounded, label: roleLabel),
              _HeroPill(icon: Icons.shield_outlined, label: securityLabel),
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
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w800),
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

class _SettingsActionCard extends StatelessWidget {
  const _SettingsActionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String meta;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: enabled
                  ? color.withValues(alpha: 0.12)
                  : AppColors.border.withValues(alpha: 0.9),
            ),
            boxShadow: AppShadows.card(color),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: enabled
                      ? color.withValues(alpha: 0.1)
                      : AppColors.border.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  icon,
                  color: enabled ? color : AppColors.textSecondary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(title),
                      style: AppTextStyles.heading3.copyWith(
                        fontWeight: FontWeight.w800,
                        color: enabled
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.t(subtitle),
                      style: AppTextStyles.body.copyWith(
                        height: 1.4,
                        color: enabled
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: enabled
                            ? color.withValues(alpha: 0.08)
                            : AppColors.border.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        meta,
                        style: AppTextStyles.caption.copyWith(
                          color: enabled ? color : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                enabled ? Icons.chevron_right_rounded : Icons.lock_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightSurface extends StatelessWidget {
  const _InsightSurface({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppShadows.card(AppColors.primary),
      ),
      child: Column(children: children),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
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
              Text(value, style: AppTextStyles.subtitle.copyWith(height: 1.35)),
            ],
          ),
        ),
      ],
    );
  }
}

class _LogoutCard extends StatelessWidget {
  const _LogoutCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppShadows.gradient(AppColors.statusCancelled),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.logout_rounded, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t('Çıkış yap'),
                        style: AppTextStyles.heading3.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.t(
                          'Mevcut cihaz oturumunu güvenli şekilde kapat.',
                        ),
                        style: AppTextStyles.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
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
