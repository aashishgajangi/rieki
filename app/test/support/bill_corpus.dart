import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rieki_core/rieki_core.dart';

import 'invoice_pdf.dart';

/// Sample supplier bills in the layouts Indian shops actually receive, with
/// hand-worked expected values. Used for PDF text tests (desktop) and for
/// OCR tests on the phone (scanned and photographed).
class SampleBill {
  final String name;
  final Future<Uint8List> Function() pdf;
  final String? gstin;
  final String billNo;
  final DateTime date;
  final List<(Rational qty, Rational rate, Rational amount)> lines;
  final Rational total;
  const SampleBill(this.name, this.pdf, {this.gstin, required this.billNo, required this.date, required this.lines, required this.total});
}

final _own = gstin('27ABCDE1234F1Z');
String get ownGstin => _own;
final _kumar = gstin('24AAAPK5678B1Z');
final _mill = gstin('27AAACS1234A1Z');
final _dist = gstin('27AACFD4321K1Z');

pw.Widget _c(String s, {bool right = false, bool bold = false, double size = 9}) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
  child: pw.Text(
    s,
    textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
    style: pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : null),
  ),
);

pw.Widget _table(List<String> head, List<List<String>> rows, Set<int> rightCols, Map<int, pw.TableColumnWidth> widths, {bool border = true}) =>
    pw.Table(
      border: border ? pw.TableBorder.all(width: 0.5) : null,
      columnWidths: widths,
      children: [
        pw.TableRow(children: [for (var i = 0; i < head.length; i++) _c(head[i], bold: true, right: rightCols.contains(i))]),
        for (final r in rows) pw.TableRow(children: [for (var i = 0; i < r.length; i++) _c(r[i], right: rightCols.contains(i))]),
      ],
    );

pw.Widget _totals(List<(String, String)> rows) => pw.Align(
  alignment: pw.Alignment.centerRight,
  child: pw.Container(
    width: 220,
    child: pw.Table(children: [for (final (l, v) in rows) pw.TableRow(children: [_c(l), _c(v, right: true)])]),
  ),
);

Future<Uint8List> _doc(PdfPageFormat f, List<pw.Widget> body, {double margin = 28}) {
  final d = pw.Document();
  d.addPage(pw.Page(pageFormat: f, margin: pw.EdgeInsets.all(margin), build: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: body)));
  return d.save();
}

/// 2. Distributor (Busy/Marg style): Disc %, GST % per line, IGST, round-off.
///    Oil 4 × 2100 − 2% (168) = 8,232; Salt 50 × 20 = 1,000; Tea 6 × 245 = 1,470
///    taxable 10,702; IGST 5% on oil+salt (461.60) + 18% on tea (264.60) = 726.20
///    10,702 + 726.20 = 11,428.20 → round-off −0.20 → 11,428.00
Future<Uint8List> _distributor() => _doc(PdfPageFormat.a4, [
  pw.Text('KUMAR TRADERS', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
  pw.Text('Wholesale Grocery, Surat'),
  pw.Text('GSTIN : $_kumar'),
  pw.SizedBox(height: 6),
  pw.Row(children: [pw.Expanded(child: pw.Text('Invoice No : KT-240')), pw.Text('Date : 06/11/2026')]),
  pw.Text('Bill To: Nisarga Foods, Pune  GSTIN: $_own'),
  pw.SizedBox(height: 8),
  _table(
    ['Sr', 'Item Name', 'HSN', 'Qty', 'Unit', 'Rate', 'Disc%', 'GST%', 'Amount'],
    [
      ['1', 'Refined Oil 15L', '1512', '4', 'Nos', '2,100.00', '2%', '5%', '8,232.00'],
      ['2', 'Salt 1kg', '2501', '50', 'Pkt', '20.00', '', '5%', '1,000.00'],
      ['3', 'Tea Dust 1kg', '0902', '6', 'Kgs', '245.00', '', '18%', '1,470.00'],
    ],
    {3, 5, 6, 7, 8},
    {0: const pw.FixedColumnWidth(22), 1: const pw.FlexColumnWidth(3)},
  ),
  pw.SizedBox(height: 6),
  _totals([('Taxable Value', '10,702.00'), ('IGST', '726.20'), ('Round Off', '(-)0.20'), ('Grand Total', '11,428.00')]),
]);

/// 3. Kirana cash memo, no GST (composition / unregistered seller).
///    Besan 5 × 90 = 450; Ghee 2 × 600 = 1,200; Jaggery 3 × 60 = 180 → 1,830
Future<Uint8List> _cashMemo() => _doc(PdfPageFormat.a5, [
  pw.Center(child: pw.Text('Ganesh Kirana Stores', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))),
  pw.Center(child: pw.Text('CASH MEMO')),
  pw.SizedBox(height: 6),
  pw.Row(children: [pw.Expanded(child: pw.Text('Bill No. 77')), pw.Text('Date: 12.10.2026')]),
  pw.SizedBox(height: 6),
  _table(
    ['Particulars', 'Qty', 'Rate', 'Amount'],
    [
      ['Besan', '5 kg', '90.00', '450.00'],
      ['Ghee', '2 kg', '600.00', '1,200.00'],
      ['Jaggery', '3 kg', '60.00', '180.00'],
    ],
    {1, 2, 3},
    {0: const pw.FlexColumnWidth(3)},
  ),
  pw.SizedBox(height: 6),
  _totals([('Total', '1,830.00')]),
]);

/// 4. Wholesale with batch + expiry columns (dates in the rows).
///    Cocoa 10 × 380 = 3,800; Choco chips 5 × 520 = 2,600 → 6,400
///    CGST 9% 576 + SGST 9% 576 → 7,552
Future<Uint8List> _batchBill() => _doc(PdfPageFormat.a4, [
  pw.Text('DELIGHT DISTRIBUTORS', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
  pw.Text('GSTIN/UIN: $_dist'),
  pw.SizedBox(height: 6),
  pw.Text('Tax Invoice   Inv No. DD/889   Dated 21-Oct-2026'),
  pw.SizedBox(height: 8),
  _table(
    ['Sl', 'Product', 'Batch', 'Exp', 'Qty', 'Rate', 'Amount'],
    [
      ['1', 'Cocoa Powder 1kg', 'C2291', '05/2027', '10', '380.00', '3,800.00'],
      ['2', 'Choco Chips 1kg', 'CH118', '03/2027', '5', '520.00', '2,600.00'],
    ],
    {4, 5, 6},
    {0: const pw.FixedColumnWidth(22), 1: const pw.FlexColumnWidth(3)},
  ),
  pw.SizedBox(height: 6),
  _totals([('Sub Total', '6,400.00'), ('CGST 9%', '576.00'), ('SGST 9%', '576.00'), ('Total Amount', '7,552.00')]),
]);

/// 5. Narrow thermal receipt: name on one line, "qty x rate  amount" below.
///    Milk 10 × 54 = 540; Paneer 2 × 380 = 760 → 1,300
Future<Uint8List> _thermal() => _doc(PdfPageFormat(58 * PdfPageFormat.mm, 120 * PdfPageFormat.mm), [
  pw.Center(child: pw.Text('SAI DAIRY', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
  pw.Text('Bill No: 3021', style: const pw.TextStyle(fontSize: 8)),
  pw.Text('Date: 07/11/2026', style: const pw.TextStyle(fontSize: 8)),
  pw.Divider(),
  for (final (n, q, r, a) in [('Milk 1L', '10', '54.00', '540.00'), ('Paneer 1kg', '2', '380.00', '760.00')]) ...[
    pw.Text(n, style: const pw.TextStyle(fontSize: 8)),
    pw.Row(children: [pw.Expanded(child: pw.Text('$q x $r', style: const pw.TextStyle(fontSize: 8))), pw.Text(a, style: const pw.TextStyle(fontSize: 8))]),
  ],
  pw.Divider(),
  pw.Row(children: [pw.Expanded(child: pw.Text('TOTAL', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))), pw.Text('1,300.00', style: const pw.TextStyle(fontSize: 9))]),
], margin: 6);

final sampleBills = <SampleBill>[
  SampleBill('1 Tally tax invoice', () => invoicePdf(_mill, _own),
      gstin: _mill, billNo: 'SFM/1042/26-27', date: DateTime(2026, 10, 5),
      lines: [(di(10), di(1500), di(15000)), (di(100), di(42), di(4200))], total: di(20160)),
  SampleBill('2 Distributor IGST + discount', _distributor,
      gstin: _kumar, billNo: 'KT-240', date: DateTime(2026, 11, 6),
      lines: [(di(4), di(2100), di(8232)), (di(50), di(20), di(1000)), (di(6), di(245), di(1470))], total: di(11428)),
  SampleBill('3 Kirana cash memo', _cashMemo,
      billNo: '77', date: DateTime(2026, 10, 12),
      lines: [(di(5), di(90), di(450)), (di(2), di(600), di(1200)), (di(3), di(60), di(180))], total: di(1830)),
  SampleBill('4 Batch + expiry columns', _batchBill,
      gstin: _dist, billNo: 'DD/889', date: DateTime(2026, 10, 21),
      lines: [(di(10), di(380), di(3800)), (di(5), di(520), di(2600))], total: di(7552)),
  SampleBill('5 Thermal receipt', _thermal,
      billNo: '3021', date: DateTime(2026, 11, 7),
      lines: [(di(10), di(54), di(540)), (di(2), di(380), di(760))], total: di(1300)),
];

/// Field-by-field comparison: list of mismatches (empty = perfect).
List<String> compareBill(SampleBill s, ReadBill b) => [
  if (s.gstin != null && b.sellerGstin != s.gstin) 'GSTIN ${b.sellerGstin}',
  if (b.billNo != s.billNo) 'bill no "${b.billNo}"',
  if (b.date != s.date) 'date ${b.date}',
  if (b.total != s.total) 'total ${b.total}',
  if (b.lines.length != s.lines.length) '${b.lines.length} lines',
  for (var i = 0; i < s.lines.length && i < b.lines.length; i++)
    if ((b.lines[i].qty, b.lines[i].rate, b.lines[i].amount) != s.lines[i]) 'line ${i + 1}: ${b.lines[i]}',
  for (final c in b.checks)
    if (c.state == CheckState.fail) 'check: ${c.label}',
];
