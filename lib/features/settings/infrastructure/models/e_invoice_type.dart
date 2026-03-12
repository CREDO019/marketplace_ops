import 'package:marketplace_ops/core/localization/app_strings.dart';

enum EInvoiceType {
  none, // Klasik fatura (kağıt / manuel)
  eArchive, // Sadece e-Arşiv
  eInvoiceAndArchive, // e-Fatura + e-Arşiv
}

extension EInvoiceTypeX on EInvoiceType {
  String get displayName {
    switch (this) {
      case EInvoiceType.none:
        return AppStrings.t('E-fatura kullanmıyorum');
      case EInvoiceType.eArchive:
        return AppStrings.t('e-Arşiv');
      case EInvoiceType.eInvoiceAndArchive:
        return AppStrings.t('e-Fatura + e-Arşiv');
    }
  }
}
