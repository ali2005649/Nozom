import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/payment.dart';
import '../theme/app_brand.dart';
import '../utils/formatters.dart';
import 'arabic_reshaper.dart';

class ReceiptPdfService {
  static const instituteName = AppBrand.name;

  static Future<void> printReceipt({
    required Payment payment,
    required String studentName,
    String? studentGrade,
  }) async {
    final receiptName = payment.receiptNumber?.isNotEmpty == true
        ? payment.receiptNumber!
        : 'إيصال-${payment.id ?? ''}';

    await Printing.layoutPdf(
      name: 'إيصال-$receiptName',
      onLayout: (format) => buildPdf(
        format: format,
        payment: payment,
        studentName: studentName,
        studentGrade: studentGrade,
      ),
    );
  }

  static Future<Uint8List> buildPdf({
    required PdfPageFormat format,
    required Payment payment,
    required String studentName,
    String? studentGrade,
  }) async {
    final fonts = await _loadFonts();
    final logo = await _loadLogo();
    final pdf = pw.Document();

    final navy = PdfColor.fromInt(0xFF0B1D36);
    final gold = PdfColor.fromInt(0xFFC9A227);
    final muted = PdfColor.fromInt(0xFF64748B);
    final line = PdfColor.fromInt(0xFFD6DEE8);

    pdf.addPage(
      pw.Page(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold),
        build: (context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: navy, width: 1.4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Container(
                    color: navy,
                    padding: const pw.EdgeInsets.fromLTRB(22, 18, 22, 18),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        if (logo != null) ...[
                          pw.Container(
                            width: 58,
                            height: 58,
                            padding: const pw.EdgeInsets.all(4),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.white,
                              borderRadius: pw.BorderRadius.circular(8),
                            ),
                            child: pw.Image(logo, fit: pw.BoxFit.contain),
                          ),
                          pw.SizedBox(width: 14),
                        ],
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              _ar(
                                instituteName,
                                style: pw.TextStyle(
                                  font: fonts.bold,
                                  fontSize: 18,
                                  color: PdfColors.white,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              _ar(
                                'إيصال استلام مبلغ',
                                style: pw.TextStyle(
                                  font: fonts.regular,
                                  fontSize: 12,
                                  color: gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(height: 4, color: gold),
                  pw.Expanded(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(28, 26, 28, 18),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                        children: [
                          pw.Align(
                            alignment: pw.Alignment.centerRight,
                            child: pw.Container(
                              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: pw.BoxDecoration(
                                border: pw.Border.all(color: gold, width: 1.1),
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                              child: pw.Row(
                                mainAxisSize: pw.MainAxisSize.min,
                                children: [
                                  _ar(
                                    'رقم الإيصال:',
                                    style: pw.TextStyle(font: fonts.bold, fontSize: 12, color: navy),
                                  ),
                                  pw.SizedBox(width: 8),
                                  pw.Text(
                                    payment.receiptNumber?.isNotEmpty == true ? payment.receiptNumber! : '—',
                                    textDirection: pw.TextDirection.ltr,
                                    style: pw.TextStyle(font: fonts.bold, fontSize: 12, color: navy),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          pw.SizedBox(height: 22),
                          _infoTable(
                            fonts: fonts,
                            navy: navy,
                            line: line,
                            rows: [
                              ('التاريخ', Formatters.displayDate(payment.date)),
                              ('اسم الطالب', studentName),
                              if (studentGrade != null && studentGrade.trim().isNotEmpty)
                                ('الصف', studentGrade),
                              ('المبلغ المدفوع', '${Formatters.amount(payment.amount)} دينار'),
                              ('نوع الدفعة', payment.typeLabel),
                              if (payment.notes != null && payment.notes!.trim().isNotEmpty)
                                ('ملاحظات', payment.notes!.trim()),
                            ],
                          ),
                          pw.SizedBox(height: 18),
                          pw.Container(
                            padding: const pw.EdgeInsets.all(14),
                            decoration: pw.BoxDecoration(
                              color: PdfColor.fromInt(0xFFF8FAFC),
                              border: pw.Border.all(color: line),
                            ),
                            child: _ar(
                              'استُلم من ولي أمر الطالب المبلغ المبيّن أعلاه لحساب $instituteName.',
                              style: pw.TextStyle(font: fonts.regular, fontSize: 11, color: muted, lineSpacing: 4),
                            ),
                          ),
                          pw.Spacer(),
                          pw.SizedBox(height: 12),
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                            children: [
                              _signatureBlock('توقيع الإدارة', fonts, navy, muted),
                              _signatureBlock('توقيع المستلم', fonts, navy, muted),
                            ],
                          ),
                          pw.SizedBox(height: 18),
                          pw.Divider(color: line),
                          pw.SizedBox(height: 8),
                          pw.Center(
                            child: _ar(
                              'تم إصدار هذا الإيصال إلكترونياً من نظام ${AppBrand.name}',
                              style: pw.TextStyle(font: fonts.regular, fontSize: 9, color: muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _infoTable({
    required _PdfFonts fonts,
    required PdfColor navy,
    required PdfColor line,
    required List<(String, String)> rows,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.symmetric(horizontal: pw.BorderSide(color: line, width: 0.8)),
      ),
      child: pw.Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) pw.Divider(color: line, height: 1),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 130,
                    child: _ar(
                      rows[i].$1,
                      style: pw.TextStyle(font: fonts.bold, fontSize: 12, color: navy),
                    ),
                  ),
                  pw.Expanded(child: _value(rows[i].$2, fonts, navy)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static pw.Widget _signatureBlock(String label, _PdfFonts fonts, PdfColor navy, PdfColor muted) {
    return pw.Column(
      children: [
        pw.SizedBox(
          width: 160,
          child: pw.Divider(color: navy, thickness: 0.8),
        ),
        pw.SizedBox(height: 6),
        _ar(
          label,
          style: pw.TextStyle(font: fonts.regular, fontSize: 11, color: muted),
        ),
      ],
    );
  }

  static pw.Widget _ar(String text, {pw.TextStyle? style}) {
    return pw.Text(
      ArabicReshaper.reshape(text),
      textDirection: pw.TextDirection.rtl,
      textAlign: pw.TextAlign.right,
      style: style,
    );
  }

  static pw.Widget _value(String text, _PdfFonts fonts, PdfColor navy) {
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
    if (hasArabic) {
      return _ar(text, style: pw.TextStyle(font: fonts.regular, fontSize: 12, color: navy));
    }
    return pw.Text(
      text,
      textDirection: pw.TextDirection.ltr,
      textAlign: pw.TextAlign.left,
      style: pw.TextStyle(font: fonts.regular, fontSize: 12, color: navy),
    );
  }

  static Future<pw.MemoryImage?> _loadLogo() async {
    try {
      final data = await rootBundle.load(AppBrand.logoAsset);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static Future<_PdfFonts> _loadFonts() async {
    if (Platform.isWindows) {
      final regular = await _fontFromWindows(const [
        r'C:\Windows\Fonts\tahoma.ttf',
        r'C:\Windows\Fonts\segoeui.ttf',
        r'C:\Windows\Fonts\arial.ttf',
      ]);
      final bold = await _fontFromWindows(const [
        r'C:\Windows\Fonts\tahomabd.ttf',
        r'C:\Windows\Fonts\segoeuib.ttf',
        r'C:\Windows\Fonts\arialbd.ttf',
      ]);
      if (regular != null) {
        return _PdfFonts(regular: regular, bold: bold ?? regular);
      }
    }

    try {
      final loaded = await Future.wait([
        PdfGoogleFonts.cairoRegular(),
        PdfGoogleFonts.cairoBold(),
      ]).timeout(const Duration(seconds: 8));
      return _PdfFonts(regular: loaded[0], bold: loaded[1]);
    } catch (_) {
      throw Exception('تعذر تحميل خط عربي لطباعة الإيصال');
    }
  }

  static Future<pw.Font?> _fontFromWindows(List<String> paths) async {
    for (final path in paths) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        return pw.Font.ttf(ByteData.sublistView(bytes));
      }
    }
    return null;
  }
}

class _PdfFonts {
  final pw.Font regular;
  final pw.Font bold;

  const _PdfFonts({required this.regular, required this.bold});
}
