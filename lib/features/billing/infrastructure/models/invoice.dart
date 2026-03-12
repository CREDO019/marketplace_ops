import 'dart:math' as math;
import 'package:marketplace_ops/core/localization/app_strings.dart';

enum InvoiceStatus {
  pending, // Fatura bekliyor
  issued, // Kesildi
  cancelled, // İptal
}

class Invoice {
  final String id;
  final String invoiceNo;
  final String orderId;
  final String channelName;
  final String customerName;
  final String? buyerIdentityNumber;
  final String? buyerIdentityScheme;
  final String? buyerAddress;
  final String? buyerCity;
  final String? buyerCountry;
  final String? buyerEmail;
  final DateTime date;
  final double total;
  final double taxTotal;
  final InvoiceStatus status;
  final String? pdfUrl;
  final String? ettn;
  final String scenario;
  final String invoiceTypeCode;
  final String currencyCode;

  Invoice({
    required this.id,
    required this.invoiceNo,
    required this.orderId,
    required this.channelName,
    required this.customerName,
    this.buyerIdentityNumber,
    this.buyerIdentityScheme,
    this.buyerAddress,
    this.buyerCity,
    this.buyerCountry,
    this.buyerEmail,
    required this.date,
    required this.total,
    required this.taxTotal,
    required this.status,
    this.pdfUrl,
    this.ettn,
    this.scenario = 'EARSIVFATURA',
    this.invoiceTypeCode = 'SATIS',
    this.currencyCode = 'TRY',
  });

  bool get hasInvoiceNumber {
    final normalized = invoiceNo.trim();
    return normalized.isNotEmpty && normalized != '-';
  }

  bool get hasPdf => (pdfUrl ?? '').trim().isNotEmpty;

  String get displayInvoiceNo =>
      hasInvoiceNumber ? invoiceNo : 'Belge no bekleniyor';

  double get netTotal => math.max(0, total - taxTotal);

  String get displayBuyerIdentity {
    final number = (buyerIdentityNumber ?? '').trim();
    if (number.isEmpty) return AppStrings.t('Kimlik bilgisi eksik');
    final scheme = (buyerIdentityScheme ?? '').trim();
    return scheme.isEmpty ? number : '$scheme: $number';
  }

  factory Invoice.fromJson(Map<String, dynamic> json) {
    InvoiceStatus parseStatus(String? s) {
      switch ((s ?? '').toLowerCase()) {
        case 'issued':
          return InvoiceStatus.issued;
        case 'cancelled':
          return InvoiceStatus.cancelled;
        case 'pending':
        default:
          return InvoiceStatus.pending;
      }
    }

    return Invoice(
      id: json['id'] as String? ?? '',
      invoiceNo: json['invoiceNo'] as String? ?? '',
      orderId: json['orderId'] as String? ?? '',
      channelName: json['channelName'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      buyerIdentityNumber: json['buyerIdentityNumber'] as String?,
      buyerIdentityScheme: json['buyerIdentityScheme'] as String?,
      buyerAddress: json['buyerAddress'] as String?,
      buyerCity: json['buyerCity'] as String?,
      buyerCountry: json['buyerCountry'] as String?,
      buyerEmail: json['buyerEmail'] as String?,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      total: (json['total'] as num?)?.toDouble() ?? 0,
      taxTotal: (json['taxTotal'] as num?)?.toDouble() ?? 0,
      status: parseStatus(json['status'] as String?),
      pdfUrl: json['pdfUrl'] as String?,
      ettn: json['ettn'] as String?,
      scenario: (json['scenario'] as String? ?? 'EARSIVFATURA').toUpperCase(),
      invoiceTypeCode: (json['invoiceTypeCode'] as String? ?? 'SATIS')
          .toUpperCase(),
      currencyCode: (json['currencyCode'] as String? ?? 'TRY').toUpperCase(),
    );
  }
}
