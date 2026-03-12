import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:marketplace_ops/features/billing/infrastructure/models/invoice_pdf_document.dart';

class InvoicePdfService {
  const InvoicePdfService._();

  static Future<pw.ThemeData>? _themeFuture;
  static Future<pw.Font>? _regularFontFuture;
  static Future<pw.Font>? _boldFontFuture;

  static Future<Uint8List> build(InvoicePdfDocument document) async {
    final textTheme = await _loadTheme();
    final regularFont = await _loadRegularFont();
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm', AppStrings.dateLocale);

    final pdf = pw.Document(
      title: document.invoiceNumber.isEmpty
          ? document.title
          : document.invoiceNumber,
      author: document.sellerTitle,
      creator: 'Marketplace Ops',
      subject: document.title,
    );

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          theme: textTheme,
          margin: const pw.EdgeInsets.fromLTRB(28, 32, 28, 32),
        ),
        build: (context) => [
          _buildHeader(document, dateFormat),
          if (document.validation.warnings.isNotEmpty)
            _buildWarningBanner(document.validation.warnings),
          pw.SizedBox(height: 18),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildPartyCard('Duzenleyen', [
                  _infoLine('Unvan', document.sellerTitle),
                  _infoLine('VKN', document.sellerTaxNumber),
                  _infoLine('Vergi dairesi', document.sellerTaxOffice),
                  _infoLine('Adres', document.sellerAddress),
                  _infoLine('Sehir', document.sellerCity),
                  _infoLine('Ulke', document.sellerCountry),
                  if ((document.sellerEmail ?? '').isNotEmpty)
                    _infoLine('E-posta', document.sellerEmail!),
                  if ((document.integratorName ?? '').isNotEmpty)
                    _infoLine('Entegrator', document.integratorName!),
                ]),
              ),
              pw.SizedBox(width: 14),
              pw.Expanded(
                child: _buildPartyCard('Alici', [
                  _infoLine('Ad / Unvan', document.buyerName),
                  _infoLine('Kimlik', document.buyerIdentityDisplay),
                  _infoLine(
                    'Adres',
                    (document.buyerAddress ?? '').isEmpty
                        ? 'Eksik'
                        : document.buyerAddress!,
                  ),
                  _infoLine(
                    'Sehir',
                    (document.buyerCity ?? '').isEmpty
                        ? 'Eksik'
                        : document.buyerCity!,
                  ),
                  _infoLine(
                    'Ulke',
                    (document.buyerCountry ?? '').isEmpty
                        ? 'Turkiye'
                        : document.buyerCountry!,
                  ),
                  if ((document.buyerEmail ?? '').isNotEmpty)
                    _infoLine('E-posta', document.buyerEmail!),
                  _infoLine('Kanal', document.channelName),
                ]),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          _buildLinesTable(document),
          pw.SizedBox(height: 18),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildMetaCard(document, regularFont: regularFont),
              ),
              pw.SizedBox(width: 14),
              pw.SizedBox(width: 180, child: _buildTotalsCard(document)),
            ],
          ),
          pw.SizedBox(height: 18),
          _buildFooter(document),
        ],
      ),
    );

    return pdf.save();
  }

  static Future<pw.ThemeData> _loadTheme() {
    _themeFuture ??= () async {
      final regularFont = await _loadRegularFont();
      final boldFont = await _loadBoldFont();
      return pw.ThemeData.withFont(base: regularFont, bold: boldFont);
    }();

    return _themeFuture!;
  }

  static Future<pw.Font> _loadRegularFont() {
    _regularFontFuture ??= () async {
      final data = await rootBundle.load('google_fonts/NotoSans-Regular.ttf');
      return pw.Font.ttf(data);
    }();

    return _regularFontFuture!;
  }

  static Future<pw.Font> _loadBoldFont() {
    _boldFontFuture ??= () async {
      final data = await rootBundle.load('google_fonts/NotoSans-Bold.ttf');
      return pw.Font.ttf(data);
    }();

    return _boldFontFuture!;
  }

  static pw.Widget _buildHeader(
    InvoicePdfDocument document,
    DateFormat dateFormat,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(18),
      decoration: pw.BoxDecoration(
        gradient: const pw.LinearGradient(
          colors: [PdfColor.fromInt(0xFF0F172A), PdfColor.fromInt(0xFF1E3A8A)],
        ),
        borderRadius: pw.BorderRadius.circular(16),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  document.title,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  document.scenario,
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  document.invoiceNumber.isEmpty
                      ? 'Belge numarasi bekleniyor'
                      : document.invoiceNumber,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: pw.BoxDecoration(
                    color: document.validation.isDraft
                        ? PdfColor.fromInt(0x1FFFFFFF)
                        : PdfColor.fromInt(0x3334D399),
                    borderRadius: pw.BorderRadius.circular(999),
                  ),
                  child: pw.Text(
                    document.validation.isDraft
                        ? 'Kontrol gerekli'
                        : 'Alanlar dogrulandi',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 18),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              _headerStat('Tarih', dateFormat.format(document.issueDate)),
              _headerStat('Siparis', document.orderNumber),
              _headerStat('ETTN', document.displayEttn),
              _headerStat('Para birimi', document.currencyCode),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _headerStat(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildWarningBanner(List<String> warnings) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 14),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFFFF7ED),
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColor.fromInt(0xFFF59E0B)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Taslak / Veri Uyarisi',
            style: pw.TextStyle(
              color: PdfColor.fromInt(0xFF9A3412),
              fontWeight: pw.FontWeight.bold,
              fontSize: 11,
            ),
          ),
          pw.SizedBox(height: 6),
          ...warnings.map(
            (warning) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Text(
                '- $warning',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPartyCard(String title, List<pw.Widget> rows) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFF8FAFC),
        borderRadius: pw.BorderRadius.circular(14),
        border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
          ),
          pw.SizedBox(height: 10),
          ...rows,
        ],
      ),
    );
  }

  static pw.Widget _infoLine(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 62,
            child: pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(value, style: const pw.TextStyle(fontSize: 9.5)),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildLinesTable(InvoicePdfDocument document) {
    final headers = ['Kalem', 'SKU', 'Adet', 'Birim', 'Tutar'];
    final data = document.lines.map((line) {
      return [
        line.description,
        line.sku,
        '${line.quantity}',
        _money(line.unitPrice, document.currencyCode),
        _money(line.total, document.currencyCode),
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      headerDecoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFE0E7FF)),
      headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      headerPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      border: pw.TableBorder.all(color: PdfColor.fromInt(0xFFE2E8F0)),
      columnWidths: {
        0: const pw.FlexColumnWidth(3.5),
        1: const pw.FlexColumnWidth(1.8),
        2: const pw.FlexColumnWidth(0.9),
        3: const pw.FlexColumnWidth(1.3),
        4: const pw.FlexColumnWidth(1.5),
      },
    );
  }

  static pw.Widget _buildMetaCard(
    InvoicePdfDocument document, {
    pw.Font? regularFont,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFF8FAFC),
        borderRadius: pw.BorderRadius.circular(14),
        border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 90,
            height: 90,
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: document.qrPayload,
              drawText: false,
              textStyle: regularFont == null
                  ? null
                  : pw.TextStyle(font: regularFont, fontNormal: regularFont),
            ),
          ),
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Karekod / Belge Ozeti',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                pw.SizedBox(height: 8),
                _infoLine('Senaryo', document.scenario),
                _infoLine('Belge tipi', document.invoiceTypeCode),
                _infoLine(
                  'KDV orani',
                  document.vatRatePercent == null
                      ? 'Tekil dagilim bekleniyor'
                      : '%${document.vatRatePercent}',
                ),
                _infoLine('Kanal', document.channelName),
                _infoLine('Siparis', document.orderNumber),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildTotalsCard(InvoicePdfDocument document) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFF0F172A),
        borderRadius: pw.BorderRadius.circular(14),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _totalLine(
            'Ara toplam',
            _money(document.netTotal, document.currencyCode),
          ),
          _totalLine('KDV', _money(document.taxTotal, document.currencyCode)),
          pw.Divider(color: PdfColors.white),
          _totalLine(
            'Genel toplam',
            _money(document.grandTotal, document.currencyCode),
            isHighlight: true,
          ),
        ],
      ),
    );
  }

  static pw.Widget _totalLine(
    String label,
    String value, {
    bool isHighlight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              label,
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: isHighlight ? 11 : 10,
              ),
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: isHighlight ? 13 : 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(InvoicePdfDocument document) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
      ),
      child: pw.Text(
        'Bu PDF, GIB kilavuzlarindaki gorunur alan mantigina gore uretilen bir gorsel temsildir. '
        'Yasal asil belge UBL-TR XML dosyasidir. PDF ile XML birebir eslesmesi icin belge numarasi, ETTN, alici VKN/TCKN, adres ve siparis kalem toplamlari tam uyusmalidir.',
        style: const pw.TextStyle(fontSize: 9),
      ),
    );
  }

  static String _money(double value, String currencyCode) {
    final symbol = currencyCode.toUpperCase() == 'TRY' ? '₺' : currencyCode;
    return '$symbol ${value.toStringAsFixed(2)}';
  }
}
