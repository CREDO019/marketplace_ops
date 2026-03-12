import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/settings/application/app_lock_controller.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/features/settings/infrastructure/device_security_service.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/security_preferences.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

const _backendSecurityProtectionsReady = false;

class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  ConsumerState<SecuritySettingsScreen> createState() =>
      _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState
    extends ConsumerState<SecuritySettingsScreen> {
  bool _initialized = false;
  late bool _biometricLock;
  late bool _twoFactorAuth;
  late bool _loginAlerts;
  late bool _maskSensitiveData;
  late bool _autoLockOnBackground;
  late SecuritySessionTimeout _sessionTimeout;

  @override
  void initState() {
    super.initState();
    final defaults = SecurityPreferences.defaults();
    _biometricLock = defaults.biometricLock;
    _twoFactorAuth = defaults.twoFactorAuth;
    _loginAlerts = defaults.loginAlerts;
    _maskSensitiveData = defaults.maskSensitiveData;
    _autoLockOnBackground = defaults.autoLockOnBackground;
    _sessionTimeout = defaults.sessionTimeout;
    Future.microtask(() {
      ref.read(settingsControllerProvider.notifier).loadSecurityPreferences();
    });
  }

  void _sync(SettingsState state) {
    if (_initialized || state.securityPreferences == null) return;
    final prefs = state.securityPreferences!;
    _initialized = true;
    _biometricLock = prefs.biometricLock;
    _twoFactorAuth = prefs.twoFactorAuth;
    _loginAlerts = prefs.loginAlerts;
    _maskSensitiveData = prefs.maskSensitiveData;
    _autoLockOnBackground = prefs.autoLockOnBackground;
    _sessionTimeout = prefs.sessionTimeout;
  }

  Future<void> _save() async {
    final currentPreferences = ref
        .read(settingsControllerProvider)
        .securityPreferences;
    final isEnablingBiometrics =
        _biometricLock && (currentPreferences?.biometricLock != true);

    if (isEnablingBiometrics) {
      try {
        final service = ref.read(deviceSecurityServiceProvider);
        final status = await service.checkAvailability();
        if (!status.canUseBiometrics) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(status.summaryLabel),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.statusCancelled,
            ),
          );
          return;
        }

        final confirmed = await service.authenticate(
          reason: 'Biyometrik kilidi etkinleştirmek için kimliğini doğrula.',
        );
        if (!confirmed) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppStrings.t(
                  'Biyometrik koruma açılmadı. Doğrulama tamamlanmadı.',
                ),
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.statusCancelled,
            ),
          );
          return;
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.statusCancelled,
          ),
        );
        return;
      }
    }

    final preferences = SecurityPreferences(
      biometricLock: _biometricLock,
      twoFactorAuth: _twoFactorAuth,
      loginAlerts: _loginAlerts,
      maskSensitiveData: _maskSensitiveData,
      autoLockOnBackground: _autoLockOnBackground,
      sessionTimeout: _sessionTimeout,
    );

    final ok = await ref
        .read(settingsControllerProvider.notifier)
        .saveSecurityPreferences(preferences);

    if (!mounted) return;

    if (ok) {
      ref.read(appLockControllerProvider.notifier).refreshDeviceStatus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('Güvenlik tercihleri kaydedildi')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.secondary,
        ),
      );
      Navigator.of(context).pop(true);
      return;
    }

    final state = ref.read(settingsControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          state.errorMessage ?? 'Güvenlik tercihleri kaydedilemedi',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.statusCancelled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageSecuritySettings)) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: AccessDeniedState(
          title: AppStrings.t('Güvenlik ayarları kapalı'),
          description: AppPermission.manageSecuritySettings.deniedDescription,
        ),
      );
    }

    final state = ref.watch(settingsControllerProvider);
    final deviceStatusAsync = ref.watch(deviceSecurityStatusProvider);
    _sync(state);

    final securityScore = [
      _biometricLock,
      _autoLockOnBackground,
      true,
    ].where((value) => value).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: _BottomBar(
        isSaving: state.isSecuritySaving,
        onTap: _save,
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
              top: -120,
              right: -70,
              child: _BackgroundOrb(
                size: 250,
                colors: [Color(0x33EF4444), Color(0x00EF4444)],
              ),
            ),
            const Positioned(
              top: 250,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x222563EB), Color(0x002563EB)],
              ),
            ),
            SafeArea(
              child:
                  state.isSecurityLoading && state.securityPreferences == null
                  ? Center(child: CircularProgressIndicator())
                  : CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 130),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate.fixed([
                              _TopBar(
                                onBack: () => Navigator.of(context).maybePop(),
                              ),
                              const SizedBox(height: 20),
                              _HeroCard(
                                securityScore: securityScore,
                                securityScoreMax: 3,
                                sessionTimeout: _sessionTimeout.displayName,
                              ),
                              const SizedBox(height: 24),
                              const _SectionHeader(
                                eyebrow: 'GÜVEN KATMANI',
                                title: 'Cihaz ve oturum güvenliği',
                                subtitle:
                                    'Bu tercihler cihaz içi güven akışını ve hassas veri görünürlüğünü belirler.',
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Cihaz biyometri durumu',
                                icon: Icons.fingerprint_rounded,
                                color: AppColors.secondary,
                                child: deviceStatusAsync.when(
                                  data: (status) =>
                                      _BiometricStatusCard(status: status),
                                  loading: () => const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: LinearProgressIndicator(
                                      minHeight: 3,
                                    ),
                                  ),
                                  error: (error, _) => Text(
                                    AppStrings.t(
                                      error.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ),
                                    ),
                                    style: AppTextStyles.body.copyWith(
                                      color: AppColors.statusCancelled,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Erişim korumaları',
                                icon: Icons.lock_rounded,
                                color: AppColors.statusCancelled,
                                child: Column(
                                  children: [
                                    _ToggleTile(
                                      label: 'Biyometrik kilit',
                                      subtitle:
                                          'Uygulamaya parmak izi / yüz doğrulama ile gir.',
                                      value: _biometricLock,
                                      onChanged: (value) => setState(
                                        () => _biometricLock = value,
                                      ),
                                    ),
                                    const Divider(height: 28),
                                    _ToggleTile(
                                      label: 'İki adımlı doğrulama',
                                      subtitle:
                                          'Hesap güvenliğini ek doğrulama ile güçlendir. Backend doğrulama akışı hazır olduğunda aktif olacak.',
                                      value: _twoFactorAuth,
                                      enabled: _backendSecurityProtectionsReady,
                                      badgeLabel: 'Yakında',
                                      onChanged: (value) => setState(
                                        () => _twoFactorAuth = value,
                                      ),
                                    ),
                                    const Divider(height: 28),
                                    _ToggleTile(
                                      label: 'Giriş uyarıları',
                                      subtitle:
                                          'Yeni oturum açıldığında bildirim üret. Sunucu tarafı oturum izleme tamamlanınca aktif olacak.',
                                      value: _loginAlerts,
                                      enabled: _backendSecurityProtectionsReady,
                                      badgeLabel: 'Yakında',
                                      onChanged: (value) =>
                                          setState(() => _loginAlerts = value),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Veri görünürlüğü',
                                icon: Icons.visibility_off_rounded,
                                color: AppColors.primary,
                                child: Column(
                                  children: [
                                    _ToggleTile(
                                      label: 'Hassas veriyi maskele',
                                      subtitle:
                                          'Vergi no ve kritik alanları yüzeyde kısalt. Görünürlük enforcement katmanı tamamlanınca aktif olacak.',
                                      value: _maskSensitiveData,
                                      enabled: false,
                                      badgeLabel: 'Yakında',
                                      onChanged: (value) => setState(
                                        () => _maskSensitiveData = value,
                                      ),
                                    ),
                                    const Divider(height: 28),
                                    _ToggleTile(
                                      label: 'Arka planda kilitle',
                                      subtitle:
                                          'Uygulama arka plana alınınca oturumu kilitle.',
                                      value: _autoLockOnBackground,
                                      onChanged: (value) => setState(
                                        () => _autoLockOnBackground = value,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Oturum zaman aşımı',
                                icon: Icons.timer_outlined,
                                color: AppColors.statusShipping,
                                child: Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: SecuritySessionTimeout.values
                                      .map(
                                        (timeout) => _TimeoutCard(
                                          label: timeout.displayName,
                                          isSelected:
                                              _sessionTimeout == timeout,
                                          onTap: () => setState(
                                            () => _sessionTimeout = timeout,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Doğruluk notu',
                                icon: Icons.info_outline_rounded,
                                color: AppColors.statusNew,
                                child: Text(
                                  AppStrings.t(
                                    'Biyometrik kilit, arka planda kilitleme ve oturum süresi cihaz seviyesinde çalışır. Hassas veri maskeleme, iki adımlı doğrulama ve giriş uyarıları için ayrıca enforcement / backend akışı gerekir.',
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
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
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
                AppStrings.t('Güvenlik'),
                style: AppTextStyles.heading1.copyWith(fontSize: 30),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t('Oturum ve veri görünürlüğü tercihlerini yönet.'),
                style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.securityScore,
    required this.securityScoreMax,
    required this.sessionTimeout,
  });

  final int securityScore;
  final int securityScoreMax;
  final String sessionTimeout;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEF4444), Color(0xFF111827)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: AppShadows.gradient(AppColors.statusCancelled),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(
                label: 'Canlı koruma $securityScore/$securityScoreMax',
                icon: Icons.shield_rounded,
              ),
              _Pill(label: sessionTimeout, icon: Icons.timer_outlined),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t('Güvenlik yüzeyi'),
            style: AppTextStyles.heading1.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Cihaz erişimi, oturum süresi ve hassas veri görünürlüğü bu katmanda tanımlanır.',
            ),
            style: AppTextStyles.body.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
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

class _BiometricStatusCard extends StatelessWidget {
  const _BiometricStatusCard({required this.status});

  final DeviceSecurityStatus status;

  @override
  Widget build(BuildContext context) {
    final tone = status.canUseBiometrics
        ? AppColors.secondary
        : AppColors.statusNew;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.withValues(alpha: 0.14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              status.canUseBiometrics
                  ? Icons.verified_user_rounded
                  : Icons.warning_amber_rounded,
              color: tone,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t(
                    status.canUseBiometrics
                        ? 'Biyometrik doğrulama hazır'
                        : 'Biyometrik hazırlık eksik',
                  ),
                  style: AppTextStyles.subtitle.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  status.summaryLabel,
                  style: AppTextStyles.body.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.badgeLabel,
  });

  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    final titleColor = enabled
        ? AppColors.textPrimary
        : AppColors.textSecondary.withValues(alpha: 0.78);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                    AppStrings.t(label),
                    style: AppTextStyles.subtitle.copyWith(
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                  if (badgeLabel != null && badgeLabel!.trim().isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.statusNew.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        AppStrings.t(badgeLabel!),
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.statusNew,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.t(subtitle),
                style: AppTextStyles.bodySecondary.copyWith(
                  height: 1.45,
                  color: enabled
                      ? AppColors.textSecondary
                      : AppColors.textSecondary.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Switch(
          value: value,
          onChanged: enabled ? onChanged : null,
          activeThumbColor: AppColors.secondary,
          activeTrackColor: AppColors.secondary.withValues(alpha: 0.35),
        ),
      ],
    );
  }
}

class _TimeoutCard extends StatelessWidget {
  const _TimeoutCard({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? AppColors.statusShipping.withValues(alpha: 0.08)
          : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? AppColors.statusShipping : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(
            AppStrings.t(label),
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w700,
              color: isSelected
                  ? AppColors.statusShipping
                  : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.isSaving, required this.onTap});

  final bool isSaving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.gradient(AppColors.statusCancelled),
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
              label: Text(isSaving ? 'Kaydediliyor...' : 'Güvenliği kaydet'),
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
