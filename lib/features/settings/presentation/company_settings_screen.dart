import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/company_settings.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/e_invoice_type.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class CompanySettingsScreen extends ConsumerStatefulWidget {
  const CompanySettingsScreen({super.key});

  @override
  ConsumerState<CompanySettingsScreen> createState() =>
      _CompanySettingsScreenState();
}

class _CompanySettingsScreenState extends ConsumerState<CompanySettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _companyNameCtrl;
  late final TextEditingController _taxNumberCtrl;
  late final TextEditingController _taxOfficeCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _countryCtrl;

  EInvoiceType _eInvoiceType = EInvoiceType.eInvoiceAndArchive;
  String _einvoiceProvider = 'Kolaysoft';
  bool _autoInvoice = true;
  bool _initialized = false;

  final _providers = const [
    'Kolaysoft',
    'Mikro Entegratör',
    'Logo Entegratör',
    'İdea',
    'Diğer',
  ];

  @override
  void initState() {
    super.initState();
    _companyNameCtrl = TextEditingController();
    _taxNumberCtrl = TextEditingController();
    _taxOfficeCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _cityCtrl = TextEditingController();
    _countryCtrl = TextEditingController(text: 'Türkiye');

    Future.microtask(() {
      ref.read(settingsControllerProvider.notifier).loadCompanySettings();
    });
  }

  @override
  void dispose() {
    _companyNameCtrl.dispose();
    _taxNumberCtrl.dispose();
    _taxOfficeCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  void _sync(SettingsState state) {
    if (_initialized || state.companySettings == null) return;
    final settings = state.companySettings!;
    _initialized = true;
    _companyNameCtrl.text = settings.companyName;
    _taxNumberCtrl.text = settings.taxNumber;
    _taxOfficeCtrl.text = settings.taxOffice;
    _addressCtrl.text = settings.address;
    _cityCtrl.text = settings.city;
    _countryCtrl.text = settings.country;
    _eInvoiceType = settings.eInvoiceType;
    _einvoiceProvider = settings.einvoiceProvider.isEmpty
        ? _einvoiceProvider
        : settings.einvoiceProvider;
    _autoInvoice = settings.autoInvoiceForMarketplaceOrders;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final current = ref.read(settingsControllerProvider).companySettings;
    final payload = CompanySettings(
      id: current?.id,
      tenantId: current?.tenantId,
      companyName: _companyNameCtrl.text.trim(),
      taxNumber: _taxNumberCtrl.text.trim(),
      taxOffice: _taxOfficeCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      country: _countryCtrl.text.trim(),
      eInvoiceType: _eInvoiceType,
      einvoiceProvider: _einvoiceProvider,
      autoInvoiceForMarketplaceOrders: _autoInvoice,
    );

    final ok = await ref
        .read(settingsControllerProvider.notifier)
        .saveCompanySettings(payload);

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('Firma ayarları kaydedildi')),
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
        content: Text(state.errorMessage ?? 'Firma ayarları kaydedilemedi'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.statusCancelled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageCompanySettings)) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: AccessDeniedState(
          title: AppStrings.t('Firma ayarları kapalı'),
          description: AppPermission.manageCompanySettings.deniedDescription,
        ),
      );
    }

    final state = ref.watch(settingsControllerProvider);
    _sync(state);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: _BottomBar(isSaving: state.isSaving, onTap: _save),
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
              const Positioned(
                top: -120,
                right: -70,
                child: _BackgroundOrb(
                  size: 250,
                  colors: [Color(0x332563EB), Color(0x002563EB)],
                ),
              ),
              const Positioned(
                top: 250,
                left: -90,
                child: _BackgroundOrb(
                  size: 220,
                  colors: [Color(0x2210B981), Color(0x0010B981)],
                ),
              ),
              SafeArea(
                child: state.isLoading && state.companySettings == null
                    ? Center(child: CircularProgressIndicator())
                    : CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 130),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate.fixed([
                                _TopBar(
                                  onBack: () =>
                                      Navigator.of(context).maybePop(),
                                ),
                                const SizedBox(height: 20),
                                _HeroCard(
                                  companyName:
                                      _companyNameCtrl.text.trim().isEmpty
                                      ? 'Firma adı bekleniyor'
                                      : _companyNameCtrl.text.trim(),
                                  taxNumber: _taxNumberCtrl.text.trim().isEmpty
                                      ? 'Vergi no girilmedi'
                                      : _taxNumberCtrl.text.trim(),
                                  invoiceLabel: _eInvoiceType.displayName,
                                ),
                                const SizedBox(height: 24),
                                const _SectionHeader(
                                  eyebrow: 'KURUM DOSYASI',
                                  title: 'Firma kimliği',
                                  subtitle:
                                      'Resmi belge üretiminde kullanılan çekirdek firma alanları burada tutulur.',
                                ),
                                const SizedBox(height: 14),
                                _SectionCard(
                                  title: 'Temel bilgiler',
                                  icon: Icons.business_rounded,
                                  color: AppColors.primary,
                                  child: Column(
                                    children: [
                                      _InputField(
                                        controller: _companyNameCtrl,
                                        label: 'Firma adı / unvan',
                                        hintText: AppStrings.t('Ticari unvan'),
                                        icon: Icons.business_rounded,
                                        validator: (value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return AppStrings.t(
                                              'Firma adı gerekli',
                                            );
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      _InputField(
                                        controller: _taxNumberCtrl,
                                        label: 'Vergi numarası',
                                        hintText: AppStrings.t(
                                          '10 veya 11 haneli vergi / kimlik no',
                                        ),
                                        icon: Icons.numbers_rounded,
                                        keyboardType: TextInputType.number,
                                        validator: (value) {
                                          final raw = value?.trim() ?? '';
                                          if (raw.isEmpty) {
                                            return AppStrings.t(
                                              'Vergi numarası gerekli',
                                            );
                                          }
                                          if (raw.length < 10) {
                                            return AppStrings.t(
                                              'Vergi numarası eksik',
                                            );
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      _InputField(
                                        controller: _taxOfficeCtrl,
                                        label: 'Vergi dairesi',
                                        hintText: AppStrings.t('Örn: Çorum'),
                                        icon: Icons.account_balance_rounded,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _SectionCard(
                                  title: 'Adres bilgileri',
                                  icon: Icons.location_on_rounded,
                                  color: AppColors.secondary,
                                  child: Column(
                                    children: [
                                      _InputField(
                                        controller: _addressCtrl,
                                        label: 'Adres',
                                        hintText: AppStrings.t(
                                          'Mahalle, cadde, no, daire',
                                        ),
                                        icon: Icons.home_rounded,
                                        maxLines: 3,
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _InputField(
                                              controller: _cityCtrl,
                                              label: 'Şehir',
                                              hintText: AppStrings.t('İl'),
                                              icon: Icons.location_city_rounded,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: _InputField(
                                              controller: _countryCtrl,
                                              label: 'Ülke',
                                              hintText: AppStrings.t('Ülke'),
                                              icon: Icons.flag_rounded,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _SectionCard(
                                  title: 'E-fatura ayarları',
                                  icon: Icons.receipt_long_rounded,
                                  color: AppColors.statusNew,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: EInvoiceType.values
                                            .map(
                                              (type) => _ChoiceCard(
                                                label: type.displayName,
                                                isSelected:
                                                    _eInvoiceType == type,
                                                onTap: () => setState(
                                                  () => _eInvoiceType = type,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                      const SizedBox(height: 16),
                                      DropdownButtonFormField<String>(
                                        initialValue:
                                            _providers.contains(
                                              _einvoiceProvider,
                                            )
                                            ? _einvoiceProvider
                                            : _providers.first,
                                        decoration: InputDecoration(
                                          labelText: AppStrings.t(
                                            'E-fatura entegratörü',
                                          ),
                                          prefixIcon: const Icon(
                                            Icons
                                                .integration_instructions_rounded,
                                          ),
                                          filled: true,
                                          fillColor: const Color(0xFFF8FAFC),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            borderSide: const BorderSide(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            borderSide: const BorderSide(
                                              color: AppColors.border,
                                            ),
                                          ),
                                        ),
                                        items: _providers
                                            .map(
                                              (provider) => DropdownMenuItem(
                                                value: provider,
                                                child: Text(provider),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) {
                                          if (value != null) {
                                            setState(
                                              () => _einvoiceProvider = value,
                                            );
                                          }
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      _SwitchTile(
                                        label:
                                            'Pazaryeri siparişlerinde otomatik belge',
                                        subtitle:
                                            'Belge oluşturma akışında otomasyon hazır olsun.',
                                        value: _autoInvoice,
                                        onChanged: (value) => setState(
                                          () => _autoInvoice = value,
                                        ),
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
                AppStrings.t('Firma ayarları'),
                style: AppTextStyles.heading1.copyWith(fontSize: 30),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t('Belge ve kurumsal kimlik alanlarını düzenle.'),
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
    required this.companyName,
    required this.taxNumber,
    required this.invoiceLabel,
  });

  final String companyName;
  final String taxNumber;
  final String invoiceLabel;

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
              _Pill(label: taxNumber, icon: Icons.numbers_rounded),
              _Pill(label: invoiceLabel, icon: Icons.receipt_long_rounded),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            companyName,
            style: AppTextStyles.heading1.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Bu bilgiler e-fatura, belge önizleme ve operasyon kimliğinde kullanılır.',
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

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    required this.hintText,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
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

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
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
          ? AppColors.statusNew.withValues(alpha: 0.08)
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
              color: isSelected ? AppColors.statusNew : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(
            AppStrings.t(label),
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w700,
              color: isSelected ? AppColors.statusNew : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t(label),
                style: AppTextStyles.subtitle.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.t(subtitle),
                style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.secondary,
          activeTrackColor: AppColors.secondary.withValues(alpha: 0.35),
        ),
      ],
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
              colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.gradient(AppColors.primary),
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
              label: Text(
                isSaving ? 'Kaydediliyor...' : 'Firma ayarlarını kaydet',
              ),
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
