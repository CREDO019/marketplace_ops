import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/app_preferences.dart';

class ThemeLanguageSettingsScreen extends ConsumerStatefulWidget {
  const ThemeLanguageSettingsScreen({super.key});

  @override
  ConsumerState<ThemeLanguageSettingsScreen> createState() =>
      _ThemeLanguageSettingsScreenState();
}

class _ThemeLanguageSettingsScreenState
    extends ConsumerState<ThemeLanguageSettingsScreen> {
  bool _initialized = false;
  late String _languageCode;

  @override
  void initState() {
    super.initState();
    _languageCode = 'tr';
    Future.microtask(() {
      ref.read(settingsControllerProvider.notifier).loadAppPreferences();
    });
  }

  void _sync(SettingsState state) {
    if (_initialized || state.appPreferences == null) return;
    _initialized = true;
    _languageCode = state.appPreferences!.languageCode;
  }

  Future<void> _save() async {
    final ok = await ref
        .read(settingsControllerProvider.notifier)
        .saveAppPreferences(
          AppPreferences(
            themePreference: AppThemePreference.light,
            languageCode: _languageCode,
          ),
        );

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('Dil tercihleri kaydedildi')),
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
          AppStrings.t(state.errorMessage ?? 'Tercihler kaydedilemedi'),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.statusCancelled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsControllerProvider);
    _sync(state);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: _BottomBar(
        isSaving: state.isAppPreferencesSaving,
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
                colors: [Color(0x3314B8A6), Color(0x0014B8A6)],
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
                  state.isAppPreferencesLoading && state.appPreferences == null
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
                                languageLabel: _languageLabel(_languageCode),
                              ),
                              const SizedBox(height: 24),
                              const _SectionHeader(
                                eyebrow: 'DİL TERCİHLERİ',
                                title: 'Dil akışı',
                                subtitle:
                                    'Uygulama artık yalnızca açık tema kullanır. Bu ekranda sadece dil seçimi yönetilir.',
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Dil tercihi',
                                icon: Icons.language_rounded,
                                color: AppColors.statusShipping,
                                child: Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children:
                                      const [
                                        (
                                          'tr',
                                          'Türkçe',
                                          'Varsayılan operasyon dili',
                                        ),
                                        (
                                          'en',
                                          'English',
                                          'Uluslararası ekip görünümü',
                                        ),
                                      ].map((item) {
                                        return _ChoiceCard(
                                          label: AppStrings.t(item.$2),
                                          description: AppStrings.t(item.$3),
                                          icon: Icons.translate_rounded,
                                          color: AppColors.statusShipping,
                                          isSelected: _languageCode == item.$1,
                                          onTap: () => setState(
                                            () => _languageCode = item.$1,
                                          ),
                                        );
                                      }).toList(),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Doğruluk notu',
                                icon: Icons.info_outline_rounded,
                                color: AppColors.statusNew,
                                child: Text(
                                  AppStrings.t(
                                    'Dil tercihi kullanıcı hesabı düzeyinde saklanır. Uygulama genelinde koyu mod desteği kaldırılmıştır ve arayüz tek açık tema üzerinden çalışır.',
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

  String _languageLabel(String code) {
    return AppStrings.languageLabel(code);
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
                AppStrings.t('Dil'),
                style: AppTextStyles.heading1.copyWith(fontSize: 30),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t('Uygulama dili tercihini yönet.'),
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
  const _HeroCard({required this.languageLabel});

  final String languageLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF14B8A6), Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: AppShadows.gradient(AppColors.statusShipping),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              const _Pill(label: 'Açık arayüz', icon: Icons.light_mode_rounded),
              _Pill(label: languageLabel, icon: Icons.language_rounded),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t('Dil tercihi'),
            style: AppTextStyles.heading1.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Uygulama artık yalnızca açık tema ile çalışır. Bu ekranda sadece aktif dil seçimi yönetilir.',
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

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String description;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Material(
        color: isSelected
            ? color.withValues(alpha: 0.08)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? color : AppColors.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                const SizedBox(height: 12),
                Text(
                  AppStrings.t(label),
                  style: AppTextStyles.subtitle.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.t(description),
                  style: AppTextStyles.caption.copyWith(height: 1.45),
                ),
              ],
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
              colors: [Color(0xFF14B8A6), Color(0xFF0F766E)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.gradient(AppColors.statusShipping),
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
              label: Text(isSaving ? 'Kaydediliyor...' : 'Tercihleri kaydet'),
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
