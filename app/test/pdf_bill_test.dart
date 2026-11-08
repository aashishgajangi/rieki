import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart' show Pdfrx, pdfrxInitialize;
import 'package:rieki/import/pdf_words.dart';
import 'package:rieki_core/rieki_core.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Unit tests don't bundle native libraries: use the PDFium that the
  // build fetched into .dart_tool (run `flutter build linux` once).
  final lib = Directory('.dart_tool/hooks_runner')
      .listSync(recursive: true)
      .whereType<File>()
      .firstWhere((f) => f.path.endsWith('libpdfium.so') || f.path.endsWith('pdfium.dll'));
  Pdfrx.pdfiumModulePath = lib.absolute.path;
  pdfInit = () => pdfrxInitialize(tmpPath: Directory.systemTemp.createTempSync('pdfrx').path);
  final seller = gstin('27AAACS1234A1Z');
  final own = gstin('27ABCDE1234F1Z');

  test('digital PDF invoice → words → bill (all checks pass)', () async {
    final words = await pdfWords(await invoicePdf(seller, own));
    expect(words.map((w) => w.text), containsAll(['Maida', '15,000.00', 'SFM/1042/26-27', seller]));
    final b = readBill(words, ownGstin: own);
    expect(b.sellerGstin, seller);
    expect(b.sellerName, 'Shree Flour Mills');
    expect(b.billNo, 'SFM/1042/26-27');
    expect(b.date, DateTime(2026, 10, 5));
    expect([for (final l in b.lines) (l.description, l.qty, l.unit, l.rate, l.amount, l.gstRate, l.hsn)], [
      ('Maida 50kg Bag', di(10), 'Bag', di(1500), di(15000), di(5), '11010000'),
      ('Sugar M-30', di(100), 'kg', di(42), di(4200), di(5), '17019910'),
    ]);
    expect((b.taxable, b.cgst, b.sgst, b.total), (di(19200), di(480), di(480), di(20160)));
    expect(b.checks.where((c) => c.state != CheckState.ok), isEmpty, reason: '${b.checks}');
  });

  test('multi-page PDF: header repeats, every line read', () async {
    final words = await pdfWords(await invoicePdf(seller, own, twoPages: true));
    expect(words.map((w) => w.page).toSet().length, greaterThan(1));
    final b = readBill(words, ownGstin: own);
    expect(b.lines.length, 42);
    expect(b.total, di(21840)); // (19,200 + 1,600) × 1.05
    expect(b.checks.where((c) => c.state != CheckState.ok), isEmpty, reason: '${b.checks}');
  });

  test('not a PDF → clear message', () async {
    await expectLater(pdfWords(Uint8List.fromList([1, 2, 3])), throwsA(isA<PdfReadError>()));
  });
}
