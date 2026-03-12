import 'package:flutter/material.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';

class WarehouseCreatePayload {
  final String code;
  final String name;
  final String warehouseType;
  final String city;
  final String country;
  final String address;
  final bool isDefault;

  const WarehouseCreatePayload({
    required this.code,
    required this.name,
    required this.warehouseType,
    required this.city,
    required this.country,
    required this.address,
    required this.isDefault,
  });
}

class _PickerOption {
  final String value;
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color color;

  const _PickerOption({
    required this.value,
    required this.title,
    required this.icon,
    required this.color,
    this.subtitle,
  });
}

const _turkiyeCities = <String>[
  'Adana',
  'Adıyaman',
  'Afyonkarahisar',
  'Ağrı',
  'Aksaray',
  'Amasya',
  'Ankara',
  'Antalya',
  'Ardahan',
  'Artvin',
  'Aydın',
  'Balıkesir',
  'Bartın',
  'Batman',
  'Bayburt',
  'Bilecik',
  'Bingöl',
  'Bitlis',
  'Bolu',
  'Burdur',
  'Bursa',
  'Çanakkale',
  'Çankırı',
  'Çorum',
  'Denizli',
  'Diyarbakır',
  'Düzce',
  'Edirne',
  'Elazığ',
  'Erzincan',
  'Erzurum',
  'Eskişehir',
  'Gaziantep',
  'Giresun',
  'Gümüşhane',
  'Hakkari',
  'Hatay',
  'Iğdır',
  'Isparta',
  'İstanbul',
  'İzmir',
  'Kahramanmaraş',
  'Karabük',
  'Karaman',
  'Kars',
  'Kastamonu',
  'Kayseri',
  'Kırıkkale',
  'Kırklareli',
  'Kırşehir',
  'Kilis',
  'Kocaeli',
  'Konya',
  'Kütahya',
  'Malatya',
  'Manisa',
  'Mardin',
  'Mersin',
  'Muğla',
  'Muş',
  'Nevşehir',
  'Niğde',
  'Ordu',
  'Osmaniye',
  'Rize',
  'Sakarya',
  'Samsun',
  'Siirt',
  'Sinop',
  'Sivas',
  'Şanlıurfa',
  'Şırnak',
  'Tekirdağ',
  'Tokat',
  'Trabzon',
  'Tunceli',
  'Uşak',
  'Van',
  'Yalova',
  'Yozgat',
  'Zonguldak',
];

const _englandCities = <String>[
  'Bath',
  'Birmingham',
  'Bradford',
  'Brighton and Hove',
  'Bristol',
  'Cambridge',
  'Canterbury',
  'Carlisle',
  'Chelmsford',
  'Chester',
  'Chichester',
  'Colchester',
  'Coventry',
  'Derby',
  'Doncaster',
  'Durham',
  'Ely',
  'Exeter',
  'Gloucester',
  'Hereford',
  'Kingston upon Hull',
  'Lancaster',
  'Leeds',
  'Leicester',
  'Lichfield',
  'Lincoln',
  'Liverpool',
  'London',
  'Manchester',
  'Milton Keynes',
  'Newcastle upon Tyne',
  'Norwich',
  'Nottingham',
  'Oxford',
  'Peterborough',
  'Plymouth',
  'Portsmouth',
  'Preston',
  'Ripon',
  'Salford',
  'Salisbury',
  'Sheffield',
  'Southampton',
  'Southend-on-Sea',
  'St Albans',
  'Stoke-on-Trent',
  'Sunderland',
  'Truro',
  'Wakefield',
  'Wells',
  'Westminster',
  'Winchester',
  'Wolverhampton',
  'Worcester',
  'York',
];

const _countryCities = <String, List<String>>{
  'Türkiye': _turkiyeCities,
  'İngiltere': _englandCities,
};

const _warehouseTypeOptions = <_PickerOption>[
  _PickerOption(
    value: 'fulfillment',
    title: 'Fulfillment',
    subtitle: 'Sipariş toplama, paketleme ve sevk için ana operasyon deposu.',
    icon: Icons.local_shipping_rounded,
    color: Color(0xFF0F766E),
  ),
  _PickerOption(
    value: 'returns',
    title: 'İade',
    subtitle: 'İade gelen ürünlerin ayrıştırıldığı operasyon alanı.',
    icon: Icons.assignment_return_rounded,
    color: Color(0xFF2563EB),
  ),
  _PickerOption(
    value: 'overflow',
    title: 'Overflow',
    subtitle: 'Taşan stok, yedek hacim ve dönemsel yoğunluk tamponu.',
    icon: Icons.layers_rounded,
    color: Color(0xFFF59E0B),
  ),
  _PickerOption(
    value: 'storefront',
    title: 'Mağaza',
    subtitle: 'Fiziksel mağaza veya mağazaya yakın mini stok alanı.',
    icon: Icons.storefront_rounded,
    color: Color(0xFF7C3AED),
  ),
  _PickerOption(
    value: 'third_party',
    title: '3PL',
    subtitle: 'Dış operasyon partneri veya üçüncü taraf lojistik noktası.',
    icon: Icons.hub_rounded,
    color: Color(0xFF0EA5E9),
  ),
];

Future<WarehouseCreatePayload?> showWarehouseCreateSheet(BuildContext context) {
  return showModalBottomSheet<WarehouseCreatePayload>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _WarehouseCreateSheet(),
  );
}

class _WarehouseCreateSheet extends StatefulWidget {
  const _WarehouseCreateSheet();

  @override
  State<_WarehouseCreateSheet> createState() => _WarehouseCreateSheetState();
}

class _WarehouseCreateSheetState extends State<_WarehouseCreateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String _warehouseType = _warehouseTypeOptions.first.value;
  String _country = 'Türkiye';
  String _city = _countryCities['Türkiye']!.first;
  bool _isDefault = false;

  List<String> get _availableCities =>
      _countryCities[_country] ?? const <String>[];

  _PickerOption get _selectedType => _warehouseTypeOptions.firstWhere(
    (option) => option.value == _warehouseType,
    orElse: () => _warehouseTypeOptions.first,
  );

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isCompact = MediaQuery.sizeOf(context).width < 560;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset + 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screenHeight * 0.9),
        child: Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(28),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: AppShadows.card(const Color(0xFF0F766E)),
            ),
            child: SafeArea(
              top: true,
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 54,
                          height: 5,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              gradient: AppGradients.secondary,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.warehouse_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.t('Yeni depo oluştur'),
                                  style: AppTextStyles.heading3,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  AppStrings.t(
                                    'İlk lokasyon otomatik açılır. Ürün stoğu bu depoya hemen bağlanabilir.',
                                  ),
                                  style: AppTextStyles.bodySecondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _SheetInput(
                        controller: _nameCtrl,
                        label: 'Depo adı',
                        hint: 'Örn: İstanbul Avrupa Fulfillment',
                        icon: Icons.home_work_rounded,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Zorunlu alan';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SheetInput(
                        controller: _codeCtrl,
                        label: 'Depo kodu',
                        hint: 'Örn: IST-AVL',
                        icon: Icons.tag_rounded,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Zorunlu alan';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        AppStrings.t('Depo tipi'),
                        style: AppTextStyles.subtitle.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        AppStrings.t(
                          'Klasik dropdown yerine operasyon tipini karttan seç. Açıklamaları anlık gör.',
                        ),
                        style: AppTextStyles.bodySecondary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _SelectionField(
                        label: 'Operasyon modeli',
                        value: _selectedType.title,
                        description: _selectedType.subtitle ?? '',
                        icon: _selectedType.icon,
                        accentColor: _selectedType.color,
                        onTap: _pickWarehouseType,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        AppStrings.t('Konum'),
                        style: AppTextStyles.subtitle.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        AppStrings.t(
                          'Ülke ve şehir-il seçimi yazılmadan yapılır. Liste seçilen ülkeye göre otomatik yenilenir.',
                        ),
                        style: AppTextStyles.bodySecondary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (isCompact)
                        Column(
                          children: [
                            _SelectionField(
                              label: 'Ülke',
                              value: _country,
                              description:
                                  '${_countryCities[_country]?.length ?? 0} seçenek hazır',
                              icon: Icons.public_rounded,
                              accentColor: const Color(0xFF0EA5E9),
                              onTap: _pickCountry,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _SelectionField(
                              label: 'Şehir / il',
                              value: _city,
                              description: AppStrings.t(
                                'Seçili ülke: $_country',
                              ),
                              icon: Icons.location_city_rounded,
                              accentColor: const Color(0xFF2563EB),
                              onTap: _pickCity,
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: _SelectionField(
                                label: 'Ülke',
                                value: _country,
                                description:
                                    '${_countryCities[_country]?.length ?? 0} seçenek hazır',
                                icon: Icons.public_rounded,
                                accentColor: const Color(0xFF0EA5E9),
                                onTap: _pickCountry,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _SelectionField(
                                label: 'Şehir / il',
                                value: _city,
                                description: AppStrings.t(
                                  'Seçili ülke: $_country',
                                ),
                                icon: Icons.location_city_rounded,
                                accentColor: const Color(0xFF2563EB),
                                onTap: _pickCity,
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _InfoPill(
                            icon: Icons.public_rounded,
                            label: _country,
                            color: const Color(0xFF0EA5E9),
                          ),
                          _InfoPill(
                            icon: Icons.location_city_rounded,
                            label: _city,
                            color: const Color(0xFF2563EB),
                          ),
                          _InfoPill(
                            icon: _selectedType.icon,
                            label: _selectedType.title,
                            color: _selectedType.color,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SheetInput(
                        controller: _addressCtrl,
                        label: 'Adres',
                        hint: 'Opsiyonel depo adresi',
                        icon: Icons.pin_drop_rounded,
                        maxLines: 2,
                        validator: (_) => null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SwitchListTile.adaptive(
                        value: _isDefault,
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.secondary,
                        title: Text(
                          AppStrings.t('Varsayılan depo yap'),
                          style: AppTextStyles.subtitle,
                        ),
                        subtitle: Text(
                          AppStrings.t(
                            'Yeni ürün ve stok girişlerinde öncelikli depo olarak kullanılır.',
                          ),
                          style: AppTextStyles.caption,
                        ),
                        onChanged: (value) =>
                            setState(() => _isDefault = value),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: AppColors.secondary.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Text(
                          AppStrings.t(
                            'İlk lokasyon kodu depo kodundan otomatik üretilir: MAIN-01',
                          ),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                          ),
                          icon: const Icon(Icons.add_home_work_rounded),
                          label: Text(
                            AppStrings.t('Depoyu oluştur'),
                            style: AppTextStyles.subtitle.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickWarehouseType() async {
    final selected = await _showPickerSheet(
      title: 'Depo tipi seç',
      subtitle: 'Her tip için operasyon rolünü kart üzerinde gör.',
      searchHint: 'Depo tipi ara',
      options: _warehouseTypeOptions,
      selectedValue: _warehouseType,
    );

    if (!mounted || selected == null) return;
    setState(() => _warehouseType = selected);
  }

  Future<void> _pickCountry() async {
    final options = _countryCities.entries
        .map(
          (entry) => _PickerOption(
            value: entry.key,
            title: entry.key,
            subtitle: '${entry.value.length} seçenek',
            icon: Icons.public_rounded,
            color: entry.key == 'Türkiye'
                ? const Color(0xFFE11D48)
                : const Color(0xFF2563EB),
          ),
        )
        .toList(growable: false);

    final selected = await _showPickerSheet(
      title: 'Ülke seç',
      subtitle: 'Şehir listesi seçtiğin ülkeye göre otomatik güncellenir.',
      searchHint: 'Ülke ara',
      options: options,
      selectedValue: _country,
    );

    if (!mounted || selected == null || selected == _country) return;

    setState(() {
      _country = selected;
      final nextCities = _countryCities[selected] ?? const <String>[];
      _city = nextCities.isEmpty ? '' : nextCities.first;
    });
  }

  Future<void> _pickCity() async {
    final options = _availableCities
        .map(
          (city) => _PickerOption(
            value: city,
            title: city,
            subtitle: _country,
            icon: Icons.location_city_rounded,
            color: const Color(0xFF2563EB),
          ),
        )
        .toList(growable: false);

    final selected = await _showPickerSheet(
      title: 'Şehir / il seç',
      subtitle: 'Şu anda $_country için hazır şehir-il listesi gösteriliyor.',
      searchHint: 'Şehir veya il ara',
      options: options,
      selectedValue: _city,
    );

    if (!mounted || selected == null) return;
    setState(() => _city = selected);
  }

  Future<String?> _showPickerSheet({
    required String title,
    required String subtitle,
    required String searchHint,
    required List<_PickerOption> options,
    required String selectedValue,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OptionPickerSheet(
        title: title,
        subtitle: subtitle,
        searchHint: searchHint,
        options: options,
        selectedValue: selectedValue,
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_country.trim().isEmpty || _city.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.t('Depo için ülke ve şehir seçimi zorunlu.'),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
      return;
    }

    Navigator.of(context).pop(
      WarehouseCreatePayload(
        code: _codeCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        warehouseType: _warehouseType,
        city: _city.trim(),
        country: _country.trim(),
        address: _addressCtrl.text.trim(),
        isDefault: _isDefault,
      ),
    );
  }
}

class _SelectionField extends StatelessWidget {
  const _SelectionField({
    required this.label,
    required this.value,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final String value;
  final String description;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accentColor.withValues(alpha: 0.14)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accentColor),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(label),
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t(value),
                      style: AppTextStyles.subtitle.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t(description),
                      style: AppTextStyles.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.expand_more_rounded, color: accentColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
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
    );
  }
}

class _OptionPickerSheet extends StatefulWidget {
  const _OptionPickerSheet({
    required this.title,
    required this.subtitle,
    required this.searchHint,
    required this.options,
    required this.selectedValue,
  });

  final String title;
  final String subtitle;
  final String searchHint;
  final List<_PickerOption> options;
  final String selectedValue;

  @override
  State<_OptionPickerSheet> createState() => _OptionPickerSheetState();
}

class _OptionPickerSheetState extends State<_OptionPickerSheet> {
  final _searchCtrl = TextEditingController();

  List<_PickerOption> get _filteredOptions {
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) return widget.options;

    return widget.options
        .where((option) {
          return option.title.toLowerCase().contains(query) ||
              (option.subtitle ?? '').toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset + 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screenHeight * 0.88),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SizedBox(
              height: constraints.maxHeight,
              child: Material(
                color: const Color(0xFFF8FAFC),
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(30),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: AppShadows.card(const Color(0xFF0F766E)),
                  ),
                  child: SafeArea(
                    top: true,
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 54,
                              height: 5,
                              decoration: BoxDecoration(
                                color: AppColors.border,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  gradient: AppGradients.secondary,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.tune_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppStrings.t(widget.title),
                                      style: AppTextStyles.heading3,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppStrings.t(widget.subtitle),
                                      style: AppTextStyles.bodySecondary,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextField(
                            controller: _searchCtrl,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: AppStrings.t(widget.searchHint),
                              hintStyle: AppTextStyles.caption,
                              prefixIcon: const Icon(Icons.search_rounded),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                borderSide: const BorderSide(
                                  color: AppColors.secondary,
                                  width: 1.6,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Expanded(
                            child: _filteredOptions.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: AppSpacing.xxl,
                                      ),
                                      child: Text(
                                        AppStrings.t('Sonuc bulunamadı'),
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: _filteredOptions.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: AppSpacing.sm),
                                    itemBuilder: (context, index) {
                                      final option = _filteredOptions[index];
                                      final isSelected =
                                          option.value == widget.selectedValue;

                                      return Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
                                          onTap: () => Navigator.of(
                                            context,
                                          ).pop(option.value),
                                          child: Ink(
                                            padding: const EdgeInsets.all(
                                              AppSpacing.md,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? option.color.withValues(
                                                      alpha: 0.1,
                                                    )
                                                  : Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(22),
                                              border: Border.all(
                                                color: isSelected
                                                    ? option.color.withValues(
                                                        alpha: 0.26,
                                                      )
                                                    : AppColors.border,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 46,
                                                  height: 46,
                                                  decoration: BoxDecoration(
                                                    color: option.color
                                                        .withValues(
                                                          alpha: 0.14,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          16,
                                                        ),
                                                  ),
                                                  child: Icon(
                                                    option.icon,
                                                    color: option.color,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.md,
                                                ),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        AppStrings.t(
                                                          option.title,
                                                        ),
                                                        style: AppTextStyles
                                                            .subtitle
                                                            .copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                            ),
                                                      ),
                                                      if (option.subtitle !=
                                                          null) ...[
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Text(
                                                          AppStrings.t(
                                                            option.subtitle!,
                                                          ),
                                                          style: AppTextStyles
                                                              .bodySecondary,
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.sm,
                                                ),
                                                AnimatedContainer(
                                                  duration: AppDurations.fast,
                                                  width: 28,
                                                  height: 28,
                                                  decoration: BoxDecoration(
                                                    color: isSelected
                                                        ? option.color
                                                        : Colors.transparent,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: isSelected
                                                          ? option.color
                                                          : AppColors.border,
                                                    ),
                                                  ),
                                                  child: Icon(
                                                    isSelected
                                                        ? Icons.check_rounded
                                                        : Icons.add_rounded,
                                                    size: 16,
                                                    color: isSelected
                                                        ? Colors.white
                                                        : AppColors
                                                              .textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SheetInput extends StatelessWidget {
  const _SheetInput({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.validator,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final String? Function(String?) validator;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      style: AppTextStyles.body,
      decoration: InputDecoration(
        labelText: AppStrings.t(label),
        hintText: AppStrings.t(hint),
        hintStyle: AppTextStyles.caption,
        labelStyle: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        prefixIcon: Icon(icon, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.secondary, width: 1.8),
        ),
      ),
    );
  }
}
