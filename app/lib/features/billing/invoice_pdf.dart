import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import 'receipt_pdf.dart';

pw.ThemeData? _theme;

Future<pw.ThemeData> pdfTheme() async => _fonts();
Future<pw.ThemeData> _fonts() async => _theme ??= pw.ThemeData.withFont(
  base: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf')),
  bold: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf')),
);

/// Builds the invoice PDF (A4). Works fully offline.
Future<Uint8List> buildInvoicePdf(RiekiStore store, int saleId, {pw.ThemeData? theme}) async {
  final s = store.sales.firstWhere((x) => x.id == saleId);
  final lines = store.saleLines.where((l) => l.saleId == saleId).toList();
  final b = store.business!;
  final taxFree = s.cgst + s.sgst + s.igst == zero && b.gstScheme != GstScheme.regular;
  final title = taxFree ? 'BILL OF SUPPLY' : 'TAX INVOICE';
  final paid = store.salesSvc.paidOnSale(saleId);
  final customer = store.customers.where((c) => c.id == s.customerId).firstOrNull;
  String state(String code) => gstStateByCode(code)?.name ?? code;
  final money = PdfColor.fromHex('#1F5C4A');

  pw.Widget cell(String t, {bool bold = false, pw.TextAlign align = pw.TextAlign.left}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    child: pw.Text(
      t,
      textAlign: align,
      style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : null),
    ),
  );

  pw.Widget kv(String k, String v, {bool bold = false}) => pw.Row(
    children: [
      pw.Expanded(
        child: pw.Text(k, style: pw.TextStyle(fontSize: 10, fontWeight: bold ? pw.FontWeight.bold : null)),
      ),
      pw.Text(
        v,
        style: pw.TextStyle(fontSize: bold ? 12 : 10, fontWeight: bold ? pw.FontWeight.bold : null),
      ),
    ],
  );

  final doc = pw.Document(title: s.invoiceNo, author: b.name, theme: theme ?? await _fonts());
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    b.name,
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: money),
                  ),
                  if (b.legalName.isNotEmpty && b.legalName != b.name)
                    pw.Text(b.legalName, style: const pw.TextStyle(fontSize: 10)),
                  if (b.address.isNotEmpty) pw.Text(b.address, style: const pw.TextStyle(fontSize: 10)),
                  if (b.phone.isNotEmpty || b.email.isNotEmpty)
                    pw.Text(
                      [if (b.phone.isNotEmpty) 'Phone ${b.phone}', if (b.email.isNotEmpty) b.email].join(' · '),
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  if (b.gstin != null) pw.Text('GSTIN ${b.gstin}', style: const pw.TextStyle(fontSize: 10)),
                  if (b.fssaiNo.isNotEmpty && packById(b.packId).labelRules.licence.isNotEmpty)
                    pw.Text('${packById(b.packId).labelRules.licence} Lic. No. ${b.fssaiNo}', style: const pw.TextStyle(fontSize: 10)),
                  pw.Text('State: ${state(b.stateCode)} (${b.stateCode})', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.Text('No. ${s.invoiceNo}', style: const pw.TextStyle(fontSize: 10)),
                pw.Text(
                  'Date ${s.date.day.toString().padLeft(2, '0')}/${s.date.month.toString().padLeft(2, '0')}/${s.date.year}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                if (s.cancelled)
                  pw.Text(
                    'CANCELLED',
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.red),
                  ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400)),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Bill to', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              pw.Text(s.customerName, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              if (s.customerGstin != null) pw.Text('GSTIN ${s.customerGstin}', style: const pw.TextStyle(fontSize: 10)),
              if (customer != null && customer.address.isNotEmpty)
                pw.Text(customer.address, style: const pw.TextStyle(fontSize: 10)),
              if (customer != null && customer.phone.isNotEmpty)
                pw.Text('Phone ${customer.phone}', style: const pw.TextStyle(fontSize: 10)),
              pw.Text(
                'Place of supply: ${state(s.placeOfSupply)} (${s.placeOfSupply})',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          columnWidths: {
            0: const pw.FixedColumnWidth(20),
            1: const pw.FlexColumnWidth(4),
            2: const pw.FixedColumnWidth(42),
            3: const pw.FixedColumnWidth(48),
            4: const pw.FixedColumnWidth(58),
            5: const pw.FixedColumnWidth(66),
            if (!taxFree) 6: const pw.FixedColumnWidth(34),
            if (!taxFree) 7: const pw.FixedColumnWidth(54),
            (taxFree ? 6 : 8): const pw.FixedColumnWidth(70),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                cell('#', bold: true),
                cell('Item', bold: true),
                cell('HSN', bold: true),
                cell('Qty', bold: true, align: pw.TextAlign.right),
                cell('Rate', bold: true, align: pw.TextAlign.right),
                cell('Taxable', bold: true, align: pw.TextAlign.right),
                if (!taxFree) cell('GST', bold: true, align: pw.TextAlign.right),
                if (!taxFree) cell('Tax', bold: true, align: pw.TextAlign.right),
                cell('Amount', bold: true, align: pw.TextAlign.right),
              ],
            ),
            for (final (i, l) in lines.indexed)
              pw.TableRow(
                children: [
                  cell('${i + 1}'),
                  cell(store.item(l.itemId)?.name ?? '?'),
                  cell(l.hsn),
                  cell('${qtyText(l.qty)} ${l.unit}', align: pw.TextAlign.right),
                  // Rate shown before GST so the columns add up.
                  cell(fixed(l.taxable / l.qty, 2), align: pw.TextAlign.right),
                  cell(fixed(l.taxable, 2), align: pw.TextAlign.right),
                  if (!taxFree) cell('${qtyText(l.gstRate)}%', align: pw.TextAlign.right),
                  if (!taxFree) cell(fixed(l.cgst + l.sgst + l.igst, 2), align: pw.TextAlign.right),
                  cell(fixed(l.taxable + l.cgst + l.sgst + l.igst, 2), align: pw.TextAlign.right),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Text('Amount in words: ${amountInWords(s.total)}', style: const pw.TextStyle(fontSize: 9)),
            ),
            pw.SizedBox(width: 20),
            pw.SizedBox(
              width: 210,
              child: pw.Column(
                children: [
                  if (sumOf(lines.map((l) => l.discount)) > zero)
                    kv('Discount given (in the rates above)', '- ${inr(sumOf(lines.map((l) => l.discount)))}'),
                  kv('Taxable value', inr(s.taxable)),
                  if (s.igst > zero) kv('IGST', inr(s.igst)),
                  if (s.cgst > zero) kv('CGST', inr(s.cgst)),
                  if (s.sgst > zero) kv('SGST', inr(s.sgst)),
                  if (s.roundOff != zero) kv('Round off', inr(s.roundOff)),
                  pw.Divider(color: PdfColors.grey400),
                  kv('Total', inr(s.total), bold: true),
                  if (s.customerId != null) ...[
                    kv('Paid', inr(paid)),
                    if (s.total - paid != zero) kv('Balance due', inr(s.total - paid), bold: true),
                  ],
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        if (b.upiId.isNotEmpty && !s.cancelled && s.total - paid > zero)
          pw.Row(
            children: [
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: upiPayLink(b.upiId, b.name, s.total - paid, s.invoiceNo),
                width: 90,
                height: 90,
              ),
              pw.SizedBox(width: 12),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Scan to pay ${inr(s.total - paid)}',
                    style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text('Any UPI app · ${b.upiId}', style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ],
          ),
        if (b.invoiceNote.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(b.invoiceNote, style: const pw.TextStyle(fontSize: 9)),
          ),
        pw.SizedBox(height: 16),
        if (b.gstScheme == GstScheme.composition)
          pw.Text(
            'Composition taxable person, not eligible to collect tax on supplies.',
            style: const pw.TextStyle(fontSize: 9),
          ),
        pw.SizedBox(height: 30),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Thank you for your business!', style: const pw.TextStyle(fontSize: 10)),
            pw.Text('For ${b.name}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

String _fileName(RiekiStore store, int saleId) =>
    '${store.sales.firstWhere((s) => s.id == saleId).invoiceNo.replaceAll('/', '-')}.pdf';

/// The bill as a PDF on [paper] (default: this device's bill paper).
Future<Uint8List> billPdf(RiekiStore store, int saleId, {BillPaper? paper}) {
  final p = paper ?? store.device?.billPaper ?? BillPaper.a4;
  return p == BillPaper.a4 ? buildInvoicePdf(store, saleId) : buildReceiptPdf(store, saleId, p);
}

PdfPageFormat _format(BillPaper p) => switch (p) {
  BillPaper.a4 => PdfPageFormat.a4,
  BillPaper.roll80 => PdfPageFormat.roll80,
  BillPaper.roll58 => PdfPageFormat.roll57,
};

/// Share sheet (WhatsApp, email…) on phones; save/share on desktop.
Future<void> shareInvoicePdf(RiekiStore store, int saleId, {BillPaper? paper}) async =>
    Printing.sharePdf(bytes: await billPdf(store, saleId, paper: paper), filename: _fileName(store, saleId));

/// Prints on this device's paper. Desktop with a saved printer: straight to
/// it; otherwise the system print dialog (any printer, or "Save as PDF").
Future<void> printInvoicePdf(RiekiStore store, int saleId, {BillPaper? paper}) async {
  final p = paper ?? store.device?.billPaper ?? BillPaper.a4;
  final url = store.device?.printerUrl ?? '';
  if (url.isNotEmpty && (await Printing.info()).directPrint) {
    final ok = await Printing.directPrintPdf(
      printer: Printer(url: url),
      name: _fileName(store, saleId),
      format: _format(p),
      onLayout: (_) => billPdf(store, saleId, paper: p),
    );
    if (ok) return;
  }
  await Printing.layoutPdf(name: _fileName(store, saleId), format: _format(p), onLayout: (_) => billPdf(store, saleId, paper: p));
}

/// UPI deep link (NPCI format) with the exact amount and bill reference.
String upiPayLink(String upiId, String payeeName, Rational amount, String note) {
  String enc(String v) => Uri.encodeComponent(v);
  return 'upi://pay?pa=${enc(upiId)}&pn=${enc(payeeName)}&am=${fixed(amount, 2)}&cu=INR&tn=${enc('Bill $note')}';
}

/// Credit note PDF (sales return) — same look as the invoice.
Future<Uint8List> buildCreditNotePdf(RiekiStore store, int noteId) async {
  final cn = store.creditNotes.firstWhere((c) => c.id == noteId);
  final sale = store.sales.firstWhere((s) => s.id == cn.saleId);
  final lines = store.creditNoteLines.where((l) => l.noteId == noteId).toList();
  final b = store.business!;
  final money = PdfColor.fromHex('#1F5C4A');
  String dt(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  pw.Widget cell(String t, {bool bold = false, pw.TextAlign align = pw.TextAlign.left}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    child: pw.Text(
      t,
      textAlign: align,
      style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : null),
    ),
  );
  pw.Widget kv(String k, String v, {bool bold = false}) => pw.Row(
    children: [
      pw.Expanded(
        child: pw.Text(k, style: pw.TextStyle(fontSize: 10, fontWeight: bold ? pw.FontWeight.bold : null)),
      ),
      pw.Text(
        v,
        style: pw.TextStyle(fontSize: bold ? 12 : 10, fontWeight: bold ? pw.FontWeight.bold : null),
      ),
    ],
  );
  final doc = pw.Document(title: cn.noteNo, author: b.name, theme: await _fonts());
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    b.name,
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: money),
                  ),
                  if (b.address.isNotEmpty) pw.Text(b.address, style: const pw.TextStyle(fontSize: 10)),
                  if (b.gstin != null) pw.Text('GSTIN ${b.gstin}', style: const pw.TextStyle(fontSize: 10)),
                  if (b.fssaiNo.isNotEmpty && packById(b.packId).labelRules.licence.isNotEmpty)
                    pw.Text('${packById(b.packId).labelRules.licence} Lic. No. ${b.fssaiNo}', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('CREDIT NOTE', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.Text('No. ${cn.noteNo}', style: const pw.TextStyle(fontSize: 10)),
                pw.Text('Date ${dt(cn.date)}', style: const pw.TextStyle(fontSize: 10)),
                pw.Text(
                  'Against invoice ${sale.invoiceNo} of ${dt(sale.date)}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 12),
        pw.Text('To: ${sale.customerName}${sale.customerGstin != null ? ' · GSTIN ${sale.customerGstin}' : ''}'),
        if (cn.reason.isNotEmpty) pw.Text('Reason: ${cn.reason}', style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                cell('Item', bold: true),
                cell('Qty', bold: true, align: pw.TextAlign.right),
                cell('Taxable', bold: true, align: pw.TextAlign.right),
                cell('GST', bold: true, align: pw.TextAlign.right),
                cell('Amount', bold: true, align: pw.TextAlign.right),
              ],
            ),
            for (final l in lines)
              pw.TableRow(
                children: [
                  cell(store.item(l.itemId)?.name ?? '?'),
                  cell(qtyText(l.qty), align: pw.TextAlign.right),
                  cell(fixed(l.taxable, 2), align: pw.TextAlign.right),
                  cell(fixed(l.cgst + l.sgst + l.igst, 2), align: pw.TextAlign.right),
                  cell(fixed(l.taxable + l.cgst + l.sgst + l.igst, 2), align: pw.TextAlign.right),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Text('Amount in words: ${amountInWords(cn.total)}', style: const pw.TextStyle(fontSize: 9)),
            ),
            pw.SizedBox(width: 20),
            pw.SizedBox(
              width: 210,
              child: pw.Column(
                children: [
                  kv('Taxable value', inr(cn.taxable)),
                  if (cn.igst > zero) kv('IGST', inr(cn.igst)),
                  if (cn.cgst > zero) kv('CGST', inr(cn.cgst)),
                  if (cn.sgst > zero) kv('SGST', inr(cn.sgst)),
                  if (cn.roundOff != zero) kv('Round off', inr(cn.roundOff)),
                  pw.Divider(color: PdfColors.grey400),
                  kv('Credit note total', inr(cn.total), bold: true),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 30),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('For ${b.name}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
        ),
      ],
    ),
  );
  return doc.save();
}

Future<void> shareCreditNotePdf(RiekiStore store, int noteId) async => Printing.sharePdf(
  bytes: await buildCreditNotePdf(store, noteId),
  filename: '${store.creditNotes.firstWhere((c) => c.id == noteId).noteNo.replaceAll('/', '-')}.pdf',
);
