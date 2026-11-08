import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:rieki/import/bill_source.dart';
import 'package:rieki/import/ocr.dart';
import 'package:rieki/import/pdf_words.dart' show pdfInit;
import 'package:rieki_core/rieki_core.dart';

import '../test/support/bill_corpus.dart';
import '../test/support/invoice_pdf.dart' show gstin, imagePdf, invoicePdf;

/// R21 on the phone: real on-device OCR (ML Kit, offline) of a bill as a
/// scanned PDF and as an imperfect "photo" (tilted, blurred, JPEG).
/// Uses its own data only — the owner's database is never opened.
Future<img.Image> renderPage(Uint8List pdf, {double dpi = 200}) async {
  await pdfInit();
  final doc = await PdfDocument.openData(pdf, sourceName: 't.pdf');
  final p = doc.pages.first;
  final w = (p.width * dpi / 72).round(), h = (p.height * dpi / 72).round();
  final r = (await p.render(width: w, height: h, fullWidth: w.toDouble(), fullHeight: h.toDouble(), backgroundColor: 0xffffffff))!;
  final out = img.Image.fromBytes(width: r.width, height: r.height, bytes: r.pixels.buffer, order: img.ChannelOrder.bgra, numChannels: 4);
  r.dispose();
  await doc.dispose();
  return out;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpOcr();
  final seller = gstin('27AAACS1234A1Z');
  final own = gstin('27ABCDE1234F1Z');

  void expectInvoice(ReadBill b) {
    expect(b.sellerGstin, seller, reason: '${b.checks}');
    expect(b.billNo, 'SFM/1042/26-27');
    expect(b.date, DateTime(2026, 10, 5));
    expect([for (final l in b.lines) (l.qty, l.rate, l.amount)], [
      (di(10), di(1500), di(15000)),
      (di(100), di(42), di(4200)),
    ], reason: '${b.lines}');
    expect(b.total, di(20160));
    expect(b.checks.where((c) => c.state == CheckState.fail), isEmpty, reason: '${b.checks}');
  }

  testWidgets('scanned PDF (no text layer) is read by OCR', (tester) async {
    final page = await renderPage(await invoicePdf(seller, own));
    // Rebuild as a picture-only PDF, like a scanner makes.
    final scan = await tester.runAsync(() async {
      final png = img.encodePng(page);
      return imagePdf(png, page.width, page.height);
    });
    final words = (await tester.runAsync(() => ocrPdf!(scan!)))!;
    final lines = groupLines(words).map((l) => l.text).toList();
    printOnFailure('OCR lines:\n${lines.take(12).join('\n')}');
    final b = (await tester.runAsync(() => readBillFile(scan!, 'scan.pdf', ownGstin: own)))!;
    expect(b.date, DateTime(2026, 10, 5), reason: lines.take(12).join(' | '));
    expectInvoice(b);
  });

  testWidgets('photo: tilted 2.5°, slightly blurred, JPEG — still read and checked', (tester) async {
    final page = await renderPage(await invoicePdf(seller, own));
    final photo = (await tester.runAsync(() async {
      var p = img.copyRotate(page, angle: 2.5, interpolation: img.Interpolation.linear);
      p = img.gaussianBlur(p, radius: 1);
      final bg = img.Image(width: p.width + 120, height: p.height + 120)..clear(img.ColorRgb8(205, 200, 190));
      img.compositeImage(bg, p, dstX: 60, dstY: 60);
      return img.encodeJpg(bg, quality: 80);
    }))!;
    final b = (await tester.runAsync(() => readBillFile(photo, 'photo.jpg', ownGstin: own)))!;
    expectInvoice(b);
  });

  testWidgets('all sample bills: scan and photo, read on the phone', (tester) async {
    final report = <String>[];
    var bad = 0;
    for (final sb in sampleBills) {
      final page = await renderPage(await sb.pdf(), dpi: 220);
      for (final kind in ['scan', 'photo']) {
        final bytes = (await tester.runAsync(() async {
          if (kind == 'scan') return imagePdf(img.encodePng(page), page.width, page.height);
          var p = img.copyRotate(page, angle: -2, interpolation: img.Interpolation.linear);
          p = img.gaussianBlur(p, radius: 1);
          final bg = img.Image(width: p.width + 100, height: p.height + 100)..clear(img.ColorRgb8(210, 205, 195));
          img.compositeImage(bg, p, dstX: 50, dstY: 50);
          return img.encodeJpg(bg, quality: 80);
        }))!;
        final words = (await tester.runAsync(() => kind == 'scan' ? ocrPdf!(bytes) : ocrImage!(bytes, variant: 0)))!;
        final b = readBill(words, ownGstin: ownGstin);
        final diff = compareBill(sb, b);
        if (diff.isNotEmpty) bad++;
        report.add('${sb.name.padRight(32)} $kind  ${diff.isEmpty ? 'PERFECT' : diff.join('; ')}');
        if (diff.isNotEmpty) {
          report.add('    OCR: ${groupLines(words).map((l) => l.words.map((w) => '${w.text}@${w.left}').join(' ')).join('\n         ')}');
        }
      }
    }
    // ignore: avoid_print
    print('BILL OCR REPORT\n${report.join('\n')}');
    expect(bad, 0, reason: report.join('\n'));
  });

  testWidgets('low-quality photos: never wrong when "complete"; report how many read', (tester) async {
    final report = <String>[];
    var wrong = 0, perfect = 0, total = 0;
    for (final sb in sampleBills) {
      final page = await renderPage(await sb.pdf(), dpi: 200);
      for (final (label, width, blur, quality) in [
        ('small 900px, blur 1, q40', 900, 1, 40),
        ('dim + blur 2, q50', 1300, 2, 50),
        ('tiny 700px, q30', 700, 0, 30),
      ]) {
        total++;
        final bytes = (await tester.runAsync(() async {
          var p = img.copyRotate(page, angle: 1.5, interpolation: img.Interpolation.linear);
          p = img.copyResize(p, width: width, interpolation: img.Interpolation.average);
          if (blur > 0) p = img.gaussianBlur(p, radius: blur);
          // Dim, washed-out light: low contrast, grey paper.
          p = img.adjustColor(p, contrast: 0.55, brightness: label.startsWith('dim') ? 0.75 : 0.95);
          return img.encodeJpg(p, quality: quality);
        }))!;
        final ReadBill? b = await tester.runAsync<ReadBill?>(
          () => readBillFile(bytes, 'photo.jpg', ownGstin: ownGstin).then<ReadBill?>((v) => v, onError: (_) => null),
        );
        final diff = b == null ? ['nothing read'] : compareBill(sb, b);
        final complete = b?.isComplete ?? false;
        if (diff.isEmpty) perfect++;
        // Safety: a reading that says it adds up must match the bill.
        final linesWrong = b != null && complete && diff.any((x) => x.startsWith('line') || x.startsWith('total'));
        if (linesWrong) wrong++;
        report.add('${sb.name.padRight(32)} ${label.padRight(26)} '
            '${diff.isEmpty ? 'PERFECT' : '${linesWrong ? 'AMOUNTS WRONG: ' : complete ? 'amounts right, text misread: ' : 'flagged: '}${diff.take(3).join('; ')}'}');
      }
    }
    // ignore: avoid_print
    print('LOW QUALITY REPORT ($perfect/$total perfect, $wrong wrong)\n${report.join('\n')}');
    expect(wrong, 0, reason: report.join('\n'));
  });
}
