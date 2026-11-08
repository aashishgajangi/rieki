import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';
import 'package:rieki_core/rieki_core.dart';

/// A PDF that could not be read, with a message for the owner.
class PdfReadError implements Exception {
  final String message;
  PdfReadError(this.message);
  @override
  String toString() => message;
}

/// Starts PDFium (bundled with the app; nothing is downloaded). Tests
/// replace it with the plain-Dart `pdfrxInitialize`.
Future<void> Function() pdfInit = pdfrxFlutterInitialize;

/// Words with positions from a PDF's text layer (digital bills: Tally,
/// Busy, Marg, e-mail PDFs). Offline. Positions are in 1/10 pt with y
/// growing downwards. Scanned PDFs (pictures only) give no words — the
/// caller then needs OCR.
Future<List<BillWord>> pdfWords(Uint8List bytes, {int maxPages = 10}) async {
  await pdfInit();
  final PdfDocument doc;
  try {
    doc = await PdfDocument.openData(bytes, sourceName: 'bill.pdf');
  } catch (_) {
    throw PdfReadError('This PDF could not be opened. It may be damaged or password protected.');
  }
  try {
    final words = <BillWord>[];
    for (final page in doc.pages.take(maxPages)) {
      final text = await page.loadStructuredText();
      words.addAll(_words(text, page.pageNumber - 1, page.height));
    }
    return words;
  } finally {
    await doc.dispose();
  }
}

List<BillWord> _words(PdfPageText t, int pageNo, double pageHeight) {
  final out = <BillWord>[];
  final chars = t.fullText;
  final buf = StringBuffer();
  double? l, top, r, bottom; // PDF space: top > bottom
  void flush() {
    if (buf.isNotEmpty && l != null) {
      out.add(
        BillWord(
          buf.toString(),
          page: pageNo,
          left: (l! * 10).round(),
          right: (r! * 10).round(),
          top: ((pageHeight - top!) * 10).round(),
          bottom: ((pageHeight - bottom!) * 10).round(),
        ),
      );
    }
    buf.clear();
    l = top = r = bottom = null;
  }

  for (var i = 0; i < chars.length && i < t.charRects.length; i++) {
    final c = chars[i];
    final rect = t.charRects[i];
    if (c.trim().isEmpty || rect.isEmpty) {
      flush();
      continue;
    }
    if (l != null) {
      final h = top! - bottom!;
      final gap = rect.left - r!;
      final sameLine = rect.bottom < top! && rect.top > bottom!;
      // Real word breaks are space characters; a gap only splits words when
      // it is wide (narrow glyphs like "1" leave small gaps inside numbers).
      if (!sameLine || gap > h * 0.6 || gap < -h) flush();
    }
    buf.write(c);
    l = l == null ? rect.left : (rect.left < l! ? rect.left : l);
    r = r == null ? rect.right : (rect.right > r! ? rect.right : r);
    top = top == null ? rect.top : (rect.top > top! ? rect.top : top);
    bottom = bottom == null ? rect.bottom : (rect.bottom < bottom! ? rect.bottom : bottom);
  }
  flush();
  return out;
}
