import 'e_invoice_type.dart';

class CompanySettings {
  final int? id;
  final int? tenantId;
  final String companyName;
  final String taxNumber;
  final String taxOffice;
  final String address;
  final String city;
  final String country;
  final EInvoiceType eInvoiceType;
  final String einvoiceProvider; // Logo, Mikro, Kolaysoft vb.
  final bool autoInvoiceForMarketplaceOrders;

  CompanySettings({
    this.id,
    this.tenantId,
    required this.companyName,
    required this.taxNumber,
    required this.taxOffice,
    required this.address,
    required this.city,
    required this.country,
    required this.eInvoiceType,
    required this.einvoiceProvider,
    required this.autoInvoiceForMarketplaceOrders,
  });

  factory CompanySettings.initialDemo() {
    return CompanySettings(
      id: 0,
      tenantId: 0,
      companyName: 'Demo Firma A.Ş.',
      taxNumber: '1234567890',
      taxOffice: 'Çorum',
      address: 'Gazi Caddesi No:10 D:3',
      city: 'Çorum',
      country: 'Türkiye',
      eInvoiceType: EInvoiceType.eInvoiceAndArchive,
      einvoiceProvider: 'Kolaysoft',
      autoInvoiceForMarketplaceOrders: true,
    );
  }

  factory CompanySettings.empty() {
    return CompanySettings(
      id: null,
      tenantId: null,
      companyName: '',
      taxNumber: '',
      taxOffice: '',
      address: '',
      city: '',
      country: 'Türkiye',
      eInvoiceType: EInvoiceType.none,
      einvoiceProvider: '',
      autoInvoiceForMarketplaceOrders: true,
    );
  }

  factory CompanySettings.fromJson(Map<String, dynamic> json) {
    EInvoiceType parseType(String? v) {
      switch ((v ?? '').toLowerCase()) {
        case 'earchive':
        case 'e_archive':
          return EInvoiceType.eArchive;
        case 'einvoiceandarchive':
        case 'e_invoice_and_archive':
        case 'e-invoice-and-archive':
        case 'e-fatura+e-arsiv':
          return EInvoiceType.eInvoiceAndArchive;
        case 'none':
        default:
          return EInvoiceType.none;
      }
    }

    String pick(Map<String, dynamic> map, List<String> keys) {
      for (final key in keys) {
        final value = map[key];
        if (value is String && value.isNotEmpty) return value;
      }
      return '';
    }

    return CompanySettings(
      id: json['id'] as int? ?? int.tryParse('${json['id']}'),
      tenantId:
          json['tenant_id'] as int? ?? int.tryParse('${json['tenant_id']}'),
      companyName: pick(json, ['companyName', 'company_name', 'name']),
      taxNumber: pick(json, ['taxNumber', 'tax_number']),
      taxOffice: pick(json, ['taxOffice', 'tax_office']),
      address: pick(json, ['address']),
      city: pick(json, ['city']),
      country: pick(json, ['country']),
      eInvoiceType: parseType(
        json['eInvoiceType'] as String? ?? json['e_invoice_type'] as String?,
      ),
      einvoiceProvider: pick(json, [
        'einvoiceProvider',
        'e_invoice_provider',
        'einvoice_provider',
      ]),
      autoInvoiceForMarketplaceOrders:
          json['autoInvoiceForMarketplaceOrders'] as bool? ??
          json['auto_invoice_for_marketplace_orders'] == 1 ||
              json['auto_invoice_for_marketplace_orders'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    String typeToString(EInvoiceType t) {
      switch (t) {
        case EInvoiceType.none:
          return 'none';
        case EInvoiceType.eArchive:
          return 'eArchive';
        case EInvoiceType.eInvoiceAndArchive:
          return 'eInvoiceAndArchive';
      }
    }

    return {
      if (id != null) 'id': id,
      if (tenantId != null) 'tenantId': tenantId,
      'companyName': companyName,
      'taxNumber': taxNumber,
      'taxOffice': taxOffice,
      'address': address,
      'city': city,
      'country': country,
      'eInvoiceType': typeToString(eInvoiceType),
      'einvoiceProvider': einvoiceProvider,
      'autoInvoiceForMarketplaceOrders': autoInvoiceForMarketplaceOrders,
    };
  }

  CompanySettings copyWith({
    int? id,
    int? tenantId,
    String? companyName,
    String? taxNumber,
    String? taxOffice,
    String? address,
    String? city,
    String? country,
    EInvoiceType? eInvoiceType,
    String? einvoiceProvider,
    bool? autoInvoiceForMarketplaceOrders,
  }) {
    return CompanySettings(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      companyName: companyName ?? this.companyName,
      taxNumber: taxNumber ?? this.taxNumber,
      taxOffice: taxOffice ?? this.taxOffice,
      address: address ?? this.address,
      city: city ?? this.city,
      country: country ?? this.country,
      eInvoiceType: eInvoiceType ?? this.eInvoiceType,
      einvoiceProvider: einvoiceProvider ?? this.einvoiceProvider,
      autoInvoiceForMarketplaceOrders:
          autoInvoiceForMarketplaceOrders ??
          this.autoInvoiceForMarketplaceOrders,
    );
  }
}
