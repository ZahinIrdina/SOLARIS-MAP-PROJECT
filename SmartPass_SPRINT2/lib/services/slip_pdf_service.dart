import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/exam_slip_data.dart';
import '../models/user_profile.dart';

/// Builds the examination slip PDF (course list + QR of the matric number)
/// and hands it to the system share/save sheet (FR02).
class SlipPdfService {
  const SlipPdfService._();

  static String fileName(UserProfile p, SlipSession s) =>
      'exam_slip_${s.label}_${p.idNumber}.pdf'
          .replaceAll('/', '-')
          .replaceAll(' ', '');

  static Future<Uint8List> build(UserProfile p, SlipSession s) async {
    final doc = pw.Document();
    const maroon = PdfColor.fromInt(0xFF960000);

    pw.Widget info(String label, String value) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 110,
            child: pw.Text(
              label,
              style: const pw.TextStyle(color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    pw.Widget cell(String t, {bool bold = false, pw.TextAlign? align}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.all(5),
          child: pw.Text(
            t,
            textAlign: align,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(14),
              color: maroon,
              child: pw.Column(
                children: [
                  pw.Text(
                    'UNIVERSITI TEKNOLOGI MALAYSIA',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'EXAMINATION SLIP',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            info('Name', p.fullName),
            info('Matric Number', p.idNumber),
            if (p.faculty.isNotEmpty) info('Faculty', p.faculty),
            info('Session', s.session),
            info('Semester', s.semester),
            pw.SizedBox(height: 14),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey500),
              columnWidths: {
                0: const pw.FixedColumnWidth(70),
                1: const pw.FlexColumnWidth(),
                2: const pw.FixedColumnWidth(45),
                3: const pw.FixedColumnWidth(45),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    cell('Code', bold: true),
                    cell('Course Title', bold: true),
                    cell('Sec', bold: true),
                    cell('Credit', bold: true),
                  ],
                ),
                for (final c in s.courses)
                  pw.TableRow(
                    children: [
                      cell(c.code),
                      cell(c.title),
                      cell(c.section),
                      cell('${c.credits}'),
                    ],
                  ),
              ],
            ),
            pw.SizedBox(height: 6),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'Total credits: ${s.totalCredits}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 24),
            pw.Center(
              child: pw.Column(
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: p.idNumber,
                    width: 150,
                    height: 150,
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Show this QR to the invigilator',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  /// Opens the share / save sheet so the student can store the PDF.
  static Future<void> download(UserProfile p, SlipSession s) async {
    final bytes = await build(p, s);
    await Printing.sharePdf(bytes: bytes, filename: fileName(p, s));
  }
}
