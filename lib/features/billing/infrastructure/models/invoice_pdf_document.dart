import 'package:marketplace_ops/core/localization/app_strings.dart';

class InvoicePdfLine {
  final String description;
  final String sku;
  final int quantity;
  final double unitPrice;
  final double total;

  const InvoicePdfLine({
    required this.description,
    required this.sku,
    required this.quantity,
    required this.unitPrice,
    required this.total,
  });
}

class InvoicePdfValidationResult {
  final List<String> blockingIssues;
  final List<String> warnings;

  const InvoicePdfValidationResult({
    this.blockingIssues = const [],
    this.warnings = const [],
  });

  bool get canGenerate => blockingIssues.isEmpty;
  bool get isDraft => warnings.isNotEmpty;
}

class InvoicePdfDocument {
  final String title;
  final String scenario;
  final String invoiceTypeCode;
  final String invoiceNumber;
  final String orderNumber;
  final String? ettn;
  final DateTime issueDate;
  final String currencyCode;
  final int? vatRatePercent;
  final String sellerTitle;
  final String sellerTaxNumber;
  final String sellerTaxOffice;
  final String sellerAddress;
  final String sellerCity;
  final String sellerCountry;
  final String? sellerEmail;
  final String? integratorName;
  final String buyerName;
  final String? buyerIdentityNumber;
  final String? buyerIdentityScheme;
  final String? buyerAddress;
  final String? buyerCity;
  final String? buyerCountry;
  final String? buyerEmail;
  final String channelName;
  final List<InvoicePdfLine> lines;
  final double netTotal;
  final double taxTotal;
  final double grandTotal;
  final InvoicePdfValidationResult validation;

  const InvoicePdfDocument({
    required this.title,
    required this.scenario,
    required this.invoiceTypeCode,
    required this.invoiceNumber,
    required this.orderNumber,
    required this.ettn,
    required this.issueDate,
    required this.currencyCode,
    required this.vatRatePercent,
    required this.sellerTitle,
    required this.sellerTaxNumber,
    required this.sellerTaxOffice,
    required this.sellerAddress,
    required this.sellerCity,
    required this.sellerCountry,
    required this.sellerEmail,
    required this.integratorName,
    required this.buyerName,
    required this.buyerIdentityNumber,
    required this.buyerIdentityScheme,
    required this.buyerAddress,
    required this.buyerCity,
    required this.buyerCountry,
    required this.buyerEmail,
    required this.channelName,
    required this.lines,
    required this.netTotal,
    required this.taxTotal,
    required this.grandTotal,
    required this.validation,
  });

  String get displayEttn {
    final value = (ettn ?? '').trim();
    return value.isEmpty ? 'ETTN bekleniyor' : value.toUpperCase();
  }

  String get buyerIdentityDisplay {
    final identity = (buyerIdentityNumber ?? '').trim();
    if (identity.isEmpty) return AppStrings.t('Kimlik/VKN eksik');
    final scheme = (buyerIdentityScheme ?? '').trim();
    return scheme.isEmpty ? identity : '$scheme: $identity';
  }

  String get qrPayload {
    final identity = (buyerIdentityNumber ?? '').trim();
    final scheme = (buyerIdentityScheme ?? '').trim();
    final payload = <String, String>{
      'vkntckn': sellerTaxNumber,
      'avkntckn': identity,
      'avkimliketiketi': scheme,
      'senaryo': scenario,
      'tip': invoiceTypeCode,
      'tarih': issueDate.toIso8601String(),
      'no': invoiceNumber,
      'ettn': ettn ?? '',
      'parabirimi': currencyCode,
      'malhizmettoplam': netTotal.toStringAsFixed(2),
      if (vatRatePercent != null) ...{
        'kdvmatrah($vatRatePercent)': netTotal.toStringAsFixed(2),
        'hesaplanankdv($vatRatePercent)': taxTotal.toStringAsFixed(2),
      } else
        'hesaplanankdv': taxTotal.toStringAsFixed(2),
      'vergidahil': grandTotal.toStringAsFixed(2),
      'odenecek': grandTotal.toStringAsFixed(2),
    };

    final lines = payload.entries
        .map((entry) => '  "${entry.key}":"${entry.value}"')
        .join(',\n');

    return AppStrings.t('{\n$lines\n}');
  }
}
