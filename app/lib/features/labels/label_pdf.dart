import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/label_service.dart';
import '../billing/invoice_pdf.dart' show pdfTheme;

/// Label paper: size of one label, and for A4 sheets the grid.
class LabelPaper {
  final String name;
  final double w, h; // one label, mm
  final int cols, rows; // 0 = one label per page (label printer)
  final double top, left, gapX, gapY; // A4 sheet layout, mm
  const LabelPaper(this.name, this.w, this.h, {this.cols = 0, this.rows = 0, this.top = 0, this.left = 0, this.gapX = 0, this.gapY = 0});
  bool get sheet => cols > 0;
  int get perSheet => cols * rows;
  bool get compact => w < 60 || h < 30;
}

const labelPapers = {
  LabelSize.l50x25: LabelPaper('50 × 25 mm (label printer)', 50, 25),
  LabelSize.l75x50: LabelPaper('75 × 50 mm (label printer)', 75, 50),
  LabelSize.l100x50: LabelPaper('100 × 50 mm (label printer)', 100, 50),
  LabelSize.l100x75: LabelPaper('100 × 75 mm (label printer)', 100, 75),
  LabelSize.a4x12: LabelPaper('A4 sheet, 12 labels (105 × 48 mm)', 105, 48, cols: 2, rows: 6, top: 4.5, left: 0),
  LabelSize.a4x21: LabelPaper('A4 sheet, 21 labels (63.5 × 38.1 mm)', 63.5, 38.1, cols: 3, rows: 7, top: 15.15, left: 7.21, gapX: 2.54),
  LabelSize.a4x65: LabelPaper('A4 sheet, 65 labels (38.1 × 21.2 mm)', 38.1, 21.2, cols: 5, rows: 13, top: 10.7, left: 4.65, gapX: 2.5),
};

const _mm = PdfPageFormat.mm;
String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

pw.Barcode? _barcodeFor(String gtin) {
  if (gtin.isEmpty) return null;
  if (validGtin(gtin)) {
    return switch (gtin.length) {
      13 => pw.Barcode.ean13(),
      8 => pw.Barcode.ean8(),
      12 => pw.Barcode.upcA(),
      _ => pw.Barcode.code128(),
    };
  }
  return pw.Barcode.code128();
}

/// Veg (green ●) / non-veg (brown ▲) symbol (food packs' label rules).
pw.Widget _mark(FoodMark m, double size) {
  final color = m == FoodMark.veg ? PdfColor.fromHex('#008000') : PdfColor.fromHex('#7B3F00');
  return pw.Container(
    width: size,
    height: size,
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: color, width: size * 0.1),
    ),
    child: pw.CustomPaint(
      size: PdfPoint(size, size),
      painter: (canvas, s) {
        canvas.setFillColor(color);
        if (m == FoodMark.veg) {
          canvas.drawEllipse(s.x / 2, s.y / 2, s.x * 0.25, s.y * 0.25);
        } else {
          canvas
            ..moveTo(s.x / 2, s.y * 0.78)
            ..lineTo(s.x * 0.8, s.y * 0.24)
            ..lineTo(s.x * 0.2, s.y * 0.24)
            ..closePath();
        }
        canvas.fillPath();
      },
    ),
  );
}

/// One label's content, laid out for [w]×[h] mm (shrinks to fit).
pw.Widget _label(LabelData d, LabelPaper p) {
  final w = p.w * _mm, h = p.h * _mm;
  final pad = (p.compact ? 1.2 : 2.0) * _mm;
  // Bigger labels get bigger text; anything too long shrinks to fit.
  final base = p.compact ? 5.5 : (p.h / 75 * 9.5).clamp(5.0, 10.0);
  pw.TextStyle st({double k = 1, bool bold = false}) =>
      pw.TextStyle(fontSize: base * k, fontWeight: bold ? pw.FontWeight.bold : null, lineSpacing: 0.4);
  pw.Widget kv(String k, String v) => pw.RichText(
    text: pw.TextSpan(
      children: [
        pw.TextSpan(text: '$k ', style: st(bold: true)),
        pw.TextSpan(text: v, style: st()),
      ],
    ),
  );
  final bc = _barcodeFor(d.gtin);
  final title = pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      if (d.mark != null) ...[_mark(d.mark!, base * 1.5), pw.SizedBox(width: 3)],
      pw.Expanded(child: pw.Text(d.name, style: st(k: 1.45, bold: true), maxLines: 2)),
    ],
  );
  final price = [
    if (d.netQty.isNotEmpty) 'Net Qty: ${d.netQty}',
    if (d.mrp != null) 'MRP ${inr(d.mrp!)} (incl. of all taxes)',
    if (d.unitPrice.isNotEmpty) 'Unit price ${d.unitPrice}',
  ].join('   ');
  final dates = ['Batch: ${d.batchNo}', 'Pkd: ${_date(d.madeOn)}', if (d.useBy != null) 'Use by: ${_date(d.useBy!)}'].join('   ');

  final List<pw.Widget> body;
  if (p.compact) {
    body = [
      title,
      pw.Text(price, style: st()),
      pw.Text(dates, style: st()),
      if (d.licenceNo.isNotEmpty) pw.Text('${d.rules.licence} ${d.licenceNo}', style: st()),
      if (bc != null) ...[
        pw.SizedBox(height: 1),
        pw.BarcodeWidget(barcode: bc, data: d.gtin, height: h * 0.28, width: w * 0.62, textStyle: st(k: 0.8)),
      ],
    ];
  } else {
    body = [
      title,
      pw.SizedBox(height: 2),
      if (d.ingredients.isNotEmpty) kv('Ingredients:', d.ingredients),
      if (d.allergens.isNotEmpty) kv('Contains:', d.allergens.join(', ')),
      pw.SizedBox(height: 2),
      pw.Text(price, style: st(bold: true)),
      pw.Text(dates, style: st(bold: true)),
      pw.SizedBox(height: 2),
      kv('Mfd. & Pkd. by:', [d.maker, if (d.address.isNotEmpty) d.address].join(', ')),
      if (d.storage.isNotEmpty) kv('Storage:', d.storage),
      if (d.care.isNotEmpty) kv('Customer care:', d.care),
      pw.SizedBox(height: 2),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          if (d.licenceNo.isNotEmpty)
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    d.rules.licence.toLowerCase(),
                    style: pw.TextStyle(fontSize: base * 1.5, fontWeight: pw.FontWeight.bold, fontStyle: pw.FontStyle.italic),
                  ),
                  pw.Text('Lic. No. ${d.licenceNo}', style: st()),
                ],
              ),
            )
          else
            pw.Spacer(),
          if (bc != null) ...[
            pw.SizedBox(width: 2),
            pw.BarcodeWidget(barcode: bc, data: d.gtin, height: base * 2.4, width: (w - 2 * pad) * 0.5, textStyle: st(k: 0.8)),
          ],
        ],
      ),
    ];
  }
  return pw.SizedBox(
    width: w,
    height: h,
    child: pw.Padding(
      padding: pw.EdgeInsets.all(pad),
      child: pw.FittedBox(
        fit: pw.BoxFit.scaleDown,
        alignment: pw.Alignment.topLeft,
        child: pw.SizedBox(
          width: w - 2 * pad,
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, mainAxisSize: pw.MainAxisSize.min, children: body),
        ),
      ),
    ),
  );
}

/// [count] labels on [size] paper. On A4 sheets the first [skip] places are
/// left empty (stickers already used).
Future<Uint8List> buildLabelsPdf(LabelData d, LabelSize size, int count, {int skip = 0, pw.ThemeData? theme}) async {
  final p = labelPapers[size]!;
  final doc = pw.Document(title: 'Labels ${d.name}', theme: theme ?? await pdfTheme());
  if (!p.sheet) {
    for (var i = 0; i < count; i++) {
      doc.addPage(pw.Page(pageFormat: PdfPageFormat(p.w * _mm, p.h * _mm), margin: pw.EdgeInsets.zero, build: (_) => _label(d, p)));
    }
  } else {
    final total = skip + count;
    for (var start = 0; start < total; start += p.perSheet) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Stack(
            children: [
              for (var i = start; i < total && i < start + p.perSheet; i++)
                if (i >= skip)
                  pw.Positioned(
                    left: (p.left + ((i - start) % p.cols) * (p.w + p.gapX)) * _mm,
                    top: (p.top + ((i - start) ~/ p.cols) * (p.h + p.gapY)) * _mm,
                    child: _label(d, p),
                  ),
            ],
          ),
        ),
      );
    }
  }
  return doc.save();
}

PdfPageFormat labelPageFormat(LabelSize s) {
  final p = labelPapers[s]!;
  return p.sheet ? PdfPageFormat.a4 : PdfPageFormat(p.w * _mm, p.h * _mm);
}
