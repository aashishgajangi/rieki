import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import 'invoice_pdf.dart';

const paperLabel = {BillPaper.a4: 'A4 page', BillPaper.roll80: '80 mm roll', BillPaper.roll58: '58 mm roll'};

/// Thermal-roll bill (80 or 58 mm): one long page, as tall as the bill.
/// Printable width: 72 mm on 80 mm paper, 48 mm on 58 mm paper.
Future<Uint8List> buildReceiptPdf(RiekiStore store, int saleId, BillPaper paper, {pw.ThemeData? theme}) async {
  assert(paper != BillPaper.a4);
  final narrow = paper == BillPaper.roll58;
  final s = store.sales.firstWhere((x) => x.id == saleId);
  final lines = store.saleLines.where((l) => l.saleId == saleId).toList()..sort((a, b) => a.id.compareTo(b.id));
  final b = store.business!;
  final taxFree = s.cgst + s.sgst + s.igst == zero && b.gstScheme != GstScheme.regular;
  final paid = store.salesSvc.paidOnSale(saleId);
  final payments = <PayMode, Rational>{};
  for (final x in store.payments.where((x) => x.saleId == saleId && !x.cancelled)) {
    payments[x.mode] = (payments[x.mode] ?? zero) + x.amount;
  }
  final incl = lines.isNotEmpty && lines.first.priceIncludesTax;
  final gross = sumOf(lines.map((l) => roundMoney(l.qty * l.price)));
  final discount = sumOf(lines.map((l) => l.discount));

  final fs = narrow ? 7.5 : 9.0;
  pw.TextStyle st({double? size, bool bold = false}) =>
      pw.TextStyle(fontSize: size ?? fs, fontWeight: bold ? pw.FontWeight.bold : null);
  pw.Widget center(String t, {double? size, bool bold = false}) =>
      pw.Center(child: pw.Text(t, textAlign: pw.TextAlign.center, style: st(size: size, bold: bold)));
  pw.Widget kv(String k, String v, {bool bold = false, double? size}) => pw.Row(
    children: [
      pw.Expanded(child: pw.Text(k, style: st(bold: bold, size: size))),
      pw.Text(v, style: st(bold: bold, size: size)),
    ],
  );
  final dash = pw.Container(
    margin: const pw.EdgeInsets.symmetric(vertical: 3),
    height: 0.7,
    color: PdfColors.black,
  );
  String two(int n) => n.toString().padLeft(2, '0');
  String money(Rational v) => fixed(v, 2);
  const modeName = {PayMode.cash: 'Cash', PayMode.upi: 'UPI', PayMode.card: 'Card', PayMode.bank: 'Bank'};

  final width = (narrow ? 58 : 80) * PdfPageFormat.mm;
  final margin = (narrow ? 5 : 4) * PdfPageFormat.mm;
  final doc = pw.Document(title: s.invoiceNo, author: b.name, theme: theme ?? await pdfTheme());
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat(width, double.infinity, marginAll: margin),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          center(b.name, size: fs + 4, bold: true),
          if (b.address.isNotEmpty) center(b.address),
          if (b.phone.isNotEmpty) center('Ph ${b.phone}'),
          if (b.gstin != null) center('GSTIN ${b.gstin}'),
          if (b.fssaiNo.isNotEmpty && packById(b.packId).labelRules.licence.isNotEmpty)
            center('${packById(b.packId).labelRules.licence} ${b.fssaiNo}'),
          pw.SizedBox(height: 4),
          center(taxFree ? 'BILL OF SUPPLY' : 'TAX INVOICE', bold: true),
          if (s.cancelled) center('CANCELLED', bold: true, size: fs + 2),
          dash,
          kv('Bill ${s.invoiceNo}', ''),
          kv('${two(s.date.day)}/${two(s.date.month)}/${s.date.year}', '${two(s.date.hour)}:${two(s.date.minute)}'),
          if (s.customerId != null) pw.Text(s.customerName, style: st(bold: true)),
          if (s.customerGstin != null) pw.Text('GSTIN ${s.customerGstin}', style: st()),
          dash,
          pw.Row(
            children: [
              pw.Expanded(child: pw.Text('Item', style: st(bold: true))),
              pw.Text('Amount', style: st(bold: true)),
            ],
          ),
          for (final l in lines) ...[
            pw.Text(store.item(l.itemId)?.name ?? '?', style: st()),
            kv('  ${qtyText(l.qty)} ${l.unit} x ${money(l.price)}', money(roundMoney(l.qty * l.price))),
          ],
          dash,
          kv('Items (${lines.length})', money(gross)),
          if (discount > zero) kv('Discount', '-${money(discount)}'),
          if (!taxFree && !incl) ...[
            kv('Taxable value', money(s.taxable)),
            if (s.igst > zero) kv('IGST', money(s.igst)),
            if (s.cgst > zero) kv('CGST', money(s.cgst)),
            if (s.sgst > zero) kv('SGST', money(s.sgst)),
          ],
          if (s.roundOff != zero) kv('Round off', money(s.roundOff)),
          pw.SizedBox(height: 2),
          kv('TOTAL', inr(s.total), bold: true, size: fs + 3),
          if (!taxFree && incl)
            pw.Text(
              'Incl. GST ${money(s.cgst + s.sgst + s.igst)} on taxable ${money(s.taxable)}',
              style: st(size: fs - 1),
            ),
          if (payments.isNotEmpty) ...[
            dash,
            for (final e in payments.entries) kv('Paid ${modeName[e.key]}', money(e.value)),
            if (s.total - paid > zero) kv('Balance due', money(s.total - paid), bold: true),
          ] else if (s.customerId != null && s.total - paid > zero) ...[
            dash,
            kv('Balance due', money(s.total - paid), bold: true),
          ],
          if (b.upiId.isNotEmpty && !s.cancelled && s.total - paid > zero) ...[
            pw.SizedBox(height: 6),
            pw.Center(
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: upiPayLink(b.upiId, b.name, s.total - paid, s.invoiceNo),
                width: narrow ? 90 : 110,
                height: narrow ? 90 : 110,
              ),
            ),
            center('Scan to pay ${inr(s.total - paid)}', bold: true),
          ],
          if (b.invoiceNote.isNotEmpty) ...[pw.SizedBox(height: 4), center(b.invoiceNote, size: fs - 0.5)],
          if (b.gstScheme == GstScheme.composition)
            center('Composition taxable person, not eligible to collect tax on supplies.', size: fs - 1),
          pw.SizedBox(height: 6),
          center('Thank you! Visit again', bold: true),
          pw.SizedBox(height: 10),
        ],
      ),
    ),
  );
  return doc.save();
}
