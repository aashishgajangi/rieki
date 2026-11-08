import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:rieki/import/pdf_words.dart';
import 'package:rieki_core/rieki_core.dart';

import 'support/invoice_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  usePdfiumForTests();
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

  // Scanned PDFs are rendered to images for OCR. This uses the patched
  // progressive renderer (third_party/pdfrx_engine) — it must still draw.
  test('page rendering works (scanned-PDF path, patched engine)', () async {
    await pdfInit();
    final doc = await PdfDocument.openData(await invoicePdf(seller, own), sourceName: 'r.pdf');
    final p = doc.pages.first;
    final img = await p.render(width: 400, height: 560, fullWidth: 400, fullHeight: 560, backgroundColor: 0xffffffff);
    expect(img, isNotNull);
    expect((img!.width, img.height), (400, 560));
    final px = img.pixels;
    var dark = 0;
    for (var i = 0; i < px.length; i += 4) {
      if (px[i] < 100 && px[i + 1] < 100 && px[i + 2] < 100) dark++;
    }
    expect(dark, greaterThan(500), reason: 'the page text was drawn');
    img.dispose();
    await doc.dispose();
  });

  test('not a PDF → clear message', () async {
    await expectLater(pdfWords(Uint8List.fromList([1, 2, 3])), throwsA(isA<PdfReadError>()));
  });
}
