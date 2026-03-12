import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/billing/infrastructure/models/invoice.dart';
import 'package:marketplace_ops/features/billing/infrastructure/models/invoice_pdf_document.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/company_settings.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/e_invoice_type.dart';

class InvoicePdfDocumentBuilder {
  const InvoicePdfDocumentBuilder._();

  static final RegExp _digitsPattern = RegExp(r'^\d+$');
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-'
    r'[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{12}$',
  );
  static final RegExp _invoiceNumberPattern = RegExp(r'^[A-Z0-9]{3}\d{13}$');

  static InvoicePdfDocument build({
    required Invoice invoice,
    required CompanySettings companySettings,
    required AuthState authState,
    Order? order,
  }) {
    final sellerTaxNumber = companySettings.taxNumber.trim();
    final buyerIdentityNumber = (invoice.buyerIdentityNumber ?? '').trim();
    final buyerIdentityScheme = (invoice.buyerIdentityScheme ?? '')
        .trim()
        .toUpperCase();
    final buyerAddress = (invoice.buyerAddress ?? '').trim();
    final buyerCity = (invoice.buyerCity ?? '').trim();
    final lines = (order?.items ?? const [])
        .map(
          (item) => InvoicePdfLine(
            description: item.name,
            sku: item.sku,
            quantity: item.quantity,
            unitPrice: item.price,
            total: item.lineTotal,
          ),
        )
        .toList(growable: false);

    final blockingIssues = <String>[];
    final warnings = <String>[];
    final lineGrossTotal = lines.fold<double>(
      0,
      (sum, line) => sum + line.total,
    );
    final vatRatePercent = _inferVatRatePercent(
      grossTotal: invoice.total,
      taxTotal: invoice.taxTotal,
    );

    if (companySettings.companyName.trim().isEmpty) {
      blockingIssues.add('Duzenleyen firma unvani eksik.');
    }
    if (sellerTaxNumber.isEmpty) {
      blockingIssues.add('Satici VKN/TCKN bilgisi eksik.');
    } else if (!_looksLikeTaxIdentity(sellerTaxNumber)) {
      blockingIssues.add(
        'Satici VKN/TCKN 10 veya 11 haneli sayisal formatta olmali.',
      );
    }
    if (companySettings.taxOffice.trim().isEmpty) {
      blockingIssues.add('Satici vergi dairesi eksik.');
    }
    if (companySettings.address.trim().isEmpty) {
      blockingIssues.add('Satici adresi eksik.');
    }
    if (companySettings.city.trim().isEmpty) {
      blockingIssues.add('Satici sehir bilgisi eksik.');
    }
    if (!_supportsScenario(
      companySettings.eInvoiceType,
      invoice.scenario.toUpperCase(),
    )) {
      blockingIssues.add(
        'Firma e-belge ayari ${invoice.scenario.toUpperCase()} senaryosu ile uyusmuyor.',
      );
    }
    if (invoice.customerName.trim().isEmpty) {
      blockingIssues.add('Alici unvani / adi soyadi eksik.');
    }
    if (buyerIdentityNumber.isEmpty) {
      blockingIssues.add('Alici VKN/TCKN bilgisi eksik.');
    } else if (buyerIdentityScheme.isEmpty) {
      blockingIssues.add('Alici kimlik tipi belirtilmeli (VKN veya TCKN).');
    } else if (!_isValidBuyerIdentity(
      number: buyerIdentityNumber,
      scheme: buyerIdentityScheme,
    )) {
      blockingIssues.add('Alici VKN/TCKN bilgisi gecersiz gorunuyor.');
    }
    if (buyerAddress.isEmpty) {
      blockingIssues.add('Alici adresi eksik.');
    }
    if (buyerCity.isEmpty) {
      blockingIssues.add('Alici sehir bilgisi eksik.');
    }
    if (lines.isEmpty) {
      blockingIssues.add('Siparis kalemleri bulunamadi.');
    }
    if (lines.any((line) => line.quantity <= 0)) {
      blockingIssues.add('Siparis kalem adetleri gecersiz.');
    }
    if (lines.any((line) => line.unitPrice <= 0 || line.total <= 0)) {
      blockingIssues.add('Siparis kalem fiyatlari gecersiz.');
    }
    if (lines.any((line) => line.description.trim().isEmpty)) {
      blockingIssues.add('Siparis kalem aciklamasi eksik.');
    }
    if (invoice.total <= 0) {
      blockingIssues.add('Belge toplami sifir veya gecersiz.');
    }
    if (invoice.taxTotal < 0 || invoice.taxTotal >= invoice.total) {
      blockingIssues.add('KDV toplami belge geneline gore gecersiz.');
    }
    if (lines.isNotEmpty && (lineGrossTotal - invoice.total).abs() > 0.05) {
      blockingIssues.add(
        'Siparis kalem toplami ile belge genel toplami uyusmuyor.',
      );
    }
    if (invoice.status == InvoiceStatus.issued ||
        invoice.status == InvoiceStatus.cancelled) {
      if (!invoice.hasInvoiceNumber) {
        blockingIssues.add('Kesilmis belgede belge numarasi zorunludur.');
      } else if (!_invoiceNumberPattern.hasMatch(invoice.invoiceNo.trim())) {
        blockingIssues.add(
          'Belge numarasi GIB formatina benzemiyor (3 hane + yil + 9 hane).',
        );
      }
      if (!_uuidPattern.hasMatch((invoice.ettn ?? '').trim())) {
        blockingIssues.add('Kesilmis belgede gecerli ETTN zorunludur.');
      }
    } else if (!invoice.hasInvoiceNumber) {
      warnings.add(
        'Belge numarasi olusmadan resmi e-fatura PDF gosterimi tamamlanmis sayilmaz.',
      );
    } else if (!_invoiceNumberPattern.hasMatch(invoice.invoiceNo.trim())) {
      warnings.add(
        'Belge numarasi resmi GIB formatina henuz uymuyor gibi gorunuyor.',
      );
    }
    if ((invoice.ettn ?? '').trim().isEmpty) {
      warnings.add(
        'ETTN eksik. Yasal XML ile birebir esleme icin ETTN gerekir.',
      );
    } else if (!_uuidPattern.hasMatch(invoice.ettn!.trim())) {
      warnings.add('ETTN UUID formatinda gorunmuyor.');
    }
    if (invoice.total > 0 && invoice.taxTotal > 0 && vatRatePercent == null) {
      warnings.add(
        'KDV orani tekil olarak dogrulanamadi. QR alani sadece toplam uzerinden uretildi.',
      );
    }

    final validation = InvoicePdfValidationResult(
      blockingIssues: blockingIssues,
      warnings: warnings,
    );

    return InvoicePdfDocument(
      title: _resolveTitle(invoice.scenario),
      scenario: invoice.scenario.toUpperCase(),
      invoiceTypeCode: invoice.invoiceTypeCode.toUpperCase(),
      invoiceNumber: invoice.hasInvoiceNumber ? invoice.invoiceNo.trim() : '',
      orderNumber: invoice.orderId.trim(),
      ettn: invoice.ettn,
      issueDate: invoice.date,
      currencyCode: invoice.currencyCode.toUpperCase(),
      vatRatePercent: vatRatePercent,
      sellerTitle: companySettings.companyName.trim(),
      sellerTaxNumber: sellerTaxNumber,
      sellerTaxOffice: companySettings.taxOffice.trim(),
      sellerAddress: companySettings.address.trim(),
      sellerCity: companySettings.city.trim(),
      sellerCountry: companySettings.country.trim().isEmpty
          ? 'Turkiye'
          : companySettings.country.trim(),
      sellerEmail: authState.userEmail,
      integratorName: companySettings.einvoiceProvider.trim().isEmpty
          ? null
          : companySettings.einvoiceProvider.trim(),
      buyerName: invoice.customerName.trim(),
      buyerIdentityNumber: invoice.buyerIdentityNumber?.trim(),
      buyerIdentityScheme: invoice.buyerIdentityScheme?.trim(),
      buyerAddress: invoice.buyerAddress?.trim(),
      buyerCity: invoice.buyerCity?.trim(),
      buyerCountry: (invoice.buyerCountry ?? '').trim().isEmpty
          ? 'Turkiye'
          : invoice.buyerCountry!.trim(),
      buyerEmail: invoice.buyerEmail?.trim(),
      channelName: invoice.channelName.trim(),
      lines: lines,
      netTotal: invoice.netTotal,
      taxTotal: invoice.taxTotal,
      grandTotal: invoice.total,
      validation: validation,
    );
  }

  static String _resolveTitle(String scenario) {
    switch (scenario.toUpperCase()) {
      case 'EARSIVFATURA':
        return 'e-Arsiv Fatura';
      case 'TEMELFATURA':
      case 'TICARIFATURA':
        return 'e-Fatura';
      default:
        return 'e-Belge';
    }
  }

  static bool _looksLikeTaxIdentity(String value) {
    return _digitsPattern.hasMatch(value) &&
        (value.length == 10 || value.length == 11);
  }

  static bool _isValidBuyerIdentity({
    required String number,
    required String scheme,
  }) {
    if (!_digitsPattern.hasMatch(number)) return false;

    switch (scheme) {
      case 'VKN':
        return number.length == 10;
      case 'TCKN':
        return _isValidTckn(number);
      default:
        return false;
    }
  }

  static bool _isValidTckn(String value) {
    if (value.length != 11 || !_digitsPattern.hasMatch(value)) {
      return false;
    }
    if (value.startsWith('0')) {
      return false;
    }

    final digits = value.split('').map(int.parse).toList(growable: false);
    final oddSum = digits[0] + digits[2] + digits[4] + digits[6] + digits[8];
    final evenSum = digits[1] + digits[3] + digits[5] + digits[7];
    final digit10 = ((oddSum * 7) - evenSum) % 10;
    final digit11 =
        digits.take(10).fold<int>(0, (sum, digit) => sum + digit) % 10;

    return digits[9] == digit10 && digits[10] == digit11;
  }

  static bool _supportsScenario(EInvoiceType type, String scenario) {
    switch (scenario) {
      case 'EARSIVFATURA':
        return type == EInvoiceType.eArchive ||
            type == EInvoiceType.eInvoiceAndArchive;
      case 'TEMELFATURA':
      case 'TICARIFATURA':
        return type == EInvoiceType.eInvoiceAndArchive;
      default:
        return type != EInvoiceType.none;
    }
  }

  static int? _inferVatRatePercent({
    required double grossTotal,
    required double taxTotal,
  }) {
    if (grossTotal <= 0 || taxTotal <= 0 || taxTotal >= grossTotal) {
      return null;
    }

    final netTotal = grossTotal - taxTotal;
    if (netTotal <= 0) return null;

    final inferred = (taxTotal / netTotal) * 100;
    const supportedRates = [1, 10, 18, 20];
    for (final rate in supportedRates) {
      if ((inferred - rate).abs() <= 0.3) {
        return rate;
      }
    }
    return null;
  }
}
