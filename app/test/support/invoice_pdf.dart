import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart' show Pdfrx, pdfrxInitialize;
import 'package:rieki/import/pdf_words.dart';
import 'package:rieki_core/rieki_core.dart';

/// Unit tests don't bundle native libraries: use the PDFium that the build
/// fetched into .dart_tool (run `flutter build linux` once).
void usePdfiumForTests() {
  final lib = Directory('.dart_tool/hooks_runner')
      .listSync(recursive: true)
      .whereType<File>()
      .firstWhere(
        (f) =>
            (Platform.isLinux && f.path.contains('linux-x64') && f.path.endsWith('libpdfium.so')) ||
            (Platform.isWindows && f.path.contains('windows-x64') && f.path.endsWith('pdfium.dll')),
      );
  Pdfrx.pdfiumModulePath = lib.absolute.path;
  pdfInit = () => pdfrxInitialize(tmpPath: Directory.systemTemp.createTempSync('pdfrx').path);
}

String gstin(String first14) => first14 + gstinCheckChar(first14);

/// A digital GST invoice like billing software prints (table with borders,
/// right-aligned numbers, header boxes).
Future<Uint8List> invoicePdf(String seller, String buyer, {bool twoPages = false}) {
  final doc = pw.Document();
  pw.Widget cell(String s, {bool right = false, bool bold = false}) => pw.Padding(
    padding: const pw.EdgeInsets.all(3),
    child: pw.Text(
      s,
      textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
      style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : null),
    ),
  );
  final rows = [
    ['1', 'Maida 50kg Bag', '11010000', '10 Bag', '1,500.00', '15,000.00'],
    ['2', 'Sugar M-30', '17019910', '100 Kgs', '42.00', '4,200.00'],
    for (var i = 0; i < (twoPages ? 40 : 0); i++) ['${i + 3}', 'Rava Fine', '11031100', '1 Kgs', '40.00', '40.00'],
  ];
  final extra = twoPages ? 40 * 40 : 0;
  final taxable = 19200 + extra;
  final half = taxable * 25 / 1000; // 2.5%
  String money(num v) {
    final s = v.toStringAsFixed(2);
    final parts = s.split('.');
    final n = parts[0];
    final grouped = n.length <= 3
        ? n
        : '${n.substring(0, n.length - 3).replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},')},${n.substring(n.length - 3)}';
    return '$grouped.${parts[1]}';
  }

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (c) => [
        pw.Center(child: pw.Text('TAX INVOICE', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
        pw.SizedBox(height: 8),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Shree Flour Mills', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Plot 12, MIDC, Pune'),
                  pw.Text('GSTIN/UIN: $seller'),
                ],
              ),
            ),
            pw.Container(
              width: 200,
              child: pw.Table(
                border: pw.TableBorder.all(width: 0.5),
                children: [
                  pw.TableRow(children: [cell('Invoice No.'), cell('Dated')]),
                  pw.TableRow(children: [cell('SFM/1042/26-27'), cell('5-Oct-2026')]),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Text('Buyer: Nisarga Foods   GSTIN/UIN: $buyer'),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(width: 0.5),
          columnWidths: {
            0: const pw.FixedColumnWidth(24),
            1: const pw.FlexColumnWidth(3),
            2: const pw.FixedColumnWidth(60),
            3: const pw.FixedColumnWidth(60),
            4: const pw.FixedColumnWidth(60),
            5: const pw.FixedColumnWidth(70),
          },
          children: [
            pw.TableRow(
              repeat: true,
              children: [
                cell('Sl', bold: true),
                cell('Description of Goods', bold: true),
                cell('HSN/SAC', bold: true),
                cell('Quantity', bold: true, right: true),
                cell('Rate', bold: true, right: true),
                cell('Amount', bold: true, right: true),
              ],
            ),
            for (final r in rows)
              pw.TableRow(
                children: [cell(r[0]), cell(r[1]), cell(r[2]), cell(r[3], right: true), cell(r[4], right: true), cell(r[5], right: true)],
              ),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Container(
            width: 220,
            child: pw.Table(
              children: [
                for (final (l, v) in [
                  ('Taxable Value', money(taxable)),
                  ('CGST @ 2.5%', money(half)),
                  ('SGST @ 2.5%', money(half)),
                  ('Grand Total', money(taxable + 2 * half)),
                ])
                  pw.TableRow(children: [cell(l), cell(v, right: true)]),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  return doc.save();
}


/// A PDF with no text layer (like a scanned bill).
Future<Uint8List> blankPdf() {
  final doc = pw.Document();
  doc.addPage(pw.Page(build: (c) => pw.Container(width: 100, height: 100, color: PdfColors.grey)));
  return doc.save();
}

/// A picture-only PDF (one page = the image), like a scanner produces.
Future<Uint8List> imagePdf(Uint8List png, int width, int height) {
  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat(width * 72 / 200, height * 72 / 200),
      margin: pw.EdgeInsets.zero,
      build: (c) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
    ),
  );
  return doc.save();
}
