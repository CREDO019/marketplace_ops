import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/invoice.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class BillingRepository {
  final ApiClient _client;

  BillingRepository(this._client);

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  Future<List<Invoice>> fetchInvoices({InvoiceStatus? status}) async {
    if (_useSupabase) {
      return _fetchInvoicesFromSupabase(status: status);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 500));
      final now = DateTime.now();
      double includedVat(double grossTotal) {
        final tax = grossTotal / 6;
        return double.parse(tax.toStringAsFixed(2));
      }

      final list = <Invoice>[
        Invoice(
          id: 'inv-9000',
          invoiceNo: '-',
          orderId: 'MP-1000',
          channelName: 'Trendyol',
          customerName: 'Müşteri 1',
          buyerIdentityNumber: '10000000146',
          buyerIdentityScheme: 'TCKN',
          buyerAddress: 'Kozyatagi Mah. Defne Sok. No:18 D:7',
          buyerCity: 'Istanbul',
          buyerCountry: 'Turkiye',
          buyerEmail: 'musteri1@example.com',
          date: now.subtract(const Duration(hours: 1)),
          total: 499.90,
          taxTotal: includedVat(499.90),
          status: InvoiceStatus.pending,
          ettn: null,
          scenario: 'EARSIVFATURA',
          invoiceTypeCode: 'SATIS',
          currencyCode: 'TRY',
        ),
        Invoice(
          id: 'inv-9001',
          invoiceNo: 'GIB2026000000001',
          orderId: 'MP-1001',
          channelName: 'Hepsiburada',
          customerName: 'Müşteri 2',
          buyerIdentityNumber: '10000000214',
          buyerIdentityScheme: 'TCKN',
          buyerAddress: 'Bahcelievler Mah. 42. Sok. No:11 D:4',
          buyerCity: 'Ankara',
          buyerCountry: 'Turkiye',
          buyerEmail: 'musteri2@example.com',
          date: now.subtract(const Duration(hours: 5)),
          total: 1299.00,
          taxTotal: includedVat(1299.00),
          status: InvoiceStatus.issued,
          pdfUrl: 'https://example.com/faturalar/MP-1001.pdf',
          ettn: '7fdf6a52-c7be-4ec7-bf79-6c1d146e6001',
          scenario: 'EARSIVFATURA',
          invoiceTypeCode: 'SATIS',
          currencyCode: 'TRY',
        ),
        Invoice(
          id: 'inv-9002',
          invoiceNo: 'GIB2026000000002',
          orderId: 'MP-1002',
          channelName: 'Amazon',
          customerName: 'Müşteri 3',
          buyerIdentityNumber: '10000000382',
          buyerIdentityScheme: 'TCKN',
          buyerAddress: 'Liman Mah. 1205 Sok. No:6 D:2',
          buyerCity: 'Izmir',
          buyerCountry: 'Turkiye',
          buyerEmail: 'musteri3@example.com',
          date: now.subtract(const Duration(hours: 9)),
          total: 599.00,
          taxTotal: includedVat(599.00),
          status: InvoiceStatus.issued,
          pdfUrl: 'https://example.com/faturalar/MP-1002.pdf',
          ettn: '7fdf6a52-c7be-4ec7-bf79-6c1d146e6002',
          scenario: 'EARSIVFATURA',
          invoiceTypeCode: 'SATIS',
          currencyCode: 'TRY',
        ),
        Invoice(
          id: 'inv-9003',
          invoiceNo: '-',
          orderId: 'MP-1003',
          channelName: 'N11',
          customerName: 'Müşteri 4',
          buyerIdentityNumber: '10000000450',
          buyerIdentityScheme: 'TCKN',
          buyerAddress: 'Cumhuriyet Mah. Lale Sok. No:9 D:5',
          buyerCity: 'Bursa',
          buyerCountry: 'Turkiye',
          buyerEmail: 'musteri4@example.com',
          date: now.subtract(const Duration(hours: 13)),
          total: 400.00,
          taxTotal: includedVat(400.00),
          status: InvoiceStatus.pending,
          ettn: null,
          scenario: 'EARSIVFATURA',
          invoiceTypeCode: 'SATIS',
          currencyCode: 'TRY',
        ),
        Invoice(
          id: 'inv-9004',
          invoiceNo: 'GIB2026000000003',
          orderId: 'MP-1004',
          channelName: 'Trendyol',
          customerName: 'Müşteri 5',
          buyerIdentityNumber: '10000000528',
          buyerIdentityScheme: 'TCKN',
          buyerAddress: 'Ihsaniye Mah. Atlas Sok. No:14 D:1',
          buyerCity: 'Kocaeli',
          buyerCountry: 'Turkiye',
          buyerEmail: 'musteri5@example.com',
          date: now.subtract(const Duration(hours: 17)),
          total: 999.50,
          taxTotal: includedVat(999.50),
          status: InvoiceStatus.cancelled,
          pdfUrl: 'https://example.com/faturalar/MP-1004.pdf',
          ettn: '7fdf6a52-c7be-4ec7-bf79-6c1d146e6003',
          scenario: 'EARSIVFATURA',
          invoiceTypeCode: 'SATIS',
          currencyCode: 'TRY',
        ),
        Invoice(
          id: 'inv-9005',
          invoiceNo: 'GIB2026000000004',
          orderId: 'MP-1005',
          channelName: 'Hepsiburada',
          customerName: 'Müşteri 6',
          buyerIdentityNumber: '10000000696',
          buyerIdentityScheme: 'TCKN',
          buyerAddress: 'Barbaros Mah. Zeytin Sok. No:3 D:8',
          buyerCity: 'Istanbul',
          buyerCountry: 'Turkiye',
          buyerEmail: 'musteri6@example.com',
          date: now.subtract(const Duration(hours: 21)),
          total: 549.90,
          taxTotal: includedVat(549.90),
          status: InvoiceStatus.issued,
          pdfUrl: 'https://example.com/faturalar/MP-1005.pdf',
          ettn: '7fdf6a52-c7be-4ec7-bf79-6c1d146e6004',
          scenario: 'EARSIVFATURA',
          invoiceTypeCode: 'SATIS',
          currencyCode: 'TRY',
        ),
      ];

      if (status != null) {
        return list.where((x) => x.status == status).toList();
      }
      return list;
    }

    try {
      final response = await _client.dio.get(
        '/billing/invoices',
        queryParameters: {if (status != null) 'status': _statusToDb(status)},
      );
      final list = (response.data as List).cast<Map<String, dynamic>>();
      return list.map(Invoice.fromJson).toList();
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message']?.toString() ?? 'Faturalar alınamadı.';
      throw Exception(msg);
    }
  }

  Future<List<Invoice>> _fetchInvoicesFromSupabase({
    InvoiceStatus? status,
  }) async {
    try {
      var query = Supabase.instance.client.from('invoices').select();
      if (status != null) {
        query = query.eq('status', _statusToDb(status));
      }

      final rows = List<Map<String, dynamic>>.from(
        await query.order('issued_at', ascending: false),
      );

      return rows.map(_invoiceFromSupabaseRow).toList(growable: false);
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase faturaları alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase faturaları alınamadı: $e'));
    }
  }

  Invoice _invoiceFromSupabaseRow(Map<String, dynamic> row) {
    final status = _statusFromDb((row['status'] ?? '').toString());
    final issuedAt =
        DateTime.tryParse('${row['issued_at'] ?? ''}') ??
        DateTime.tryParse('${row['created_at'] ?? ''}') ??
        DateTime.now();

    return Invoice(
      id: (row['id'] ?? '').toString(),
      invoiceNo: (row['invoice_no'] ?? '-').toString(),
      orderId: (row['order_id'] ?? '').toString(),
      channelName: (row['channel_name'] ?? '').toString(),
      customerName: (row['customer_name'] ?? '').toString(),
      buyerIdentityNumber: row['buyer_identity_number']?.toString(),
      buyerIdentityScheme: row['buyer_identity_scheme']?.toString(),
      buyerAddress: row['buyer_address']?.toString(),
      buyerCity: row['buyer_city']?.toString(),
      buyerCountry: row['buyer_country']?.toString(),
      buyerEmail: row['buyer_email']?.toString(),
      date: issuedAt,
      total: _asDouble(row['total']),
      taxTotal: _asDouble(row['tax_total']),
      status: status,
      pdfUrl: row['pdf_url']?.toString(),
      ettn: row['ettn']?.toString(),
      scenario: (row['document_profile'] ?? 'EARSIVFATURA').toString(),
      invoiceTypeCode: (row['invoice_type_code'] ?? 'SATIS').toString(),
      currencyCode: (row['currency_code'] ?? 'TRY').toString(),
    );
  }

  InvoiceStatus _statusFromDb(String value) {
    switch (value.toLowerCase()) {
      case 'issued':
        return InvoiceStatus.issued;
      case 'cancelled':
        return InvoiceStatus.cancelled;
      case 'pending':
      default:
        return InvoiceStatus.pending;
    }
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? 0}') ?? 0;
  }

  String _statusToDb(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.pending:
        return 'pending';
      case InvoiceStatus.issued:
        return 'issued';
      case InvoiceStatus.cancelled:
        return 'cancelled';
    }
  }
}
