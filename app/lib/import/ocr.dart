import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:rieki_core/rieki_core.dart';

import 'bill_source.dart';
import 'pdf_words.dart' show pdfInit;

/// On-device OCR with Google ML Kit (Latin model bundled in the app — works
/// offline, nothing is uploaded). Android/iOS only.
void setUpOcr() {
  if (!(Platform.isAndroid || Platform.isIOS)) return;
  ocrImage = (bytes) async => _ocrBytes(bytes, page: 0);
  ocrPdf = _ocrPdf;
}

Future<List<BillWord>> _ocrBytes(Uint8List bytes, {required int page, String ext = 'jpg'}) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/rieki_ocr_${DateTime.now().microsecondsSinceEpoch}.$ext');
  await f.writeAsBytes(bytes, flush: true);
  final r = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final res = await r.processImage(InputImage.fromFilePath(f.path));
    return wordsFromOcr(res, page: page);
  } finally {
    await r.close();
    if (f.existsSync()) f.deleteSync();
  }
}

/// Scanned PDF: render each page (≈200 dpi) and read it.
Future<List<BillWord>> _ocrPdf(Uint8List bytes) async {
  await pdfInit();
  final doc = await PdfDocument.openData(bytes, sourceName: 'scan.pdf');
  try {
    final out = <BillWord>[];
    for (final p in doc.pages.take(6)) {
      final scale = 200 / 72;
      final w = (p.width * scale).round(), h = (p.height * scale).round();
      final image = await p.render(width: w, height: h, fullWidth: w.toDouble(), fullHeight: h.toDouble(), backgroundColor: 0xffffffff);
      if (image == null) continue;
      final png = img.encodePng(
        img.Image.fromBytes(width: image.width, height: image.height, bytes: image.pixels.buffer, order: img.ChannelOrder.bgra, numChannels: 4),
      );
      image.dispose();
      out.addAll(await _ocrBytes(png, page: p.pageNumber - 1, ext: 'png'));
    }
    return out;
  } finally {
    await doc.dispose();
  }
}

/// Words from ML Kit, straightened: a photo taken at a slight angle is
/// rotated back by the median line angle so rows line up again.
List<BillWord> wordsFromOcr(RecognizedText res, {int page = 0}) {
  final angles = <double>[
    for (final b in res.blocks)
      for (final l in b.lines)
        if (l.angle != null && l.text.length > 3) l.angle!,
  ]..sort();
  final deg = angles.isEmpty ? 0.0 : angles[angles.length ~/ 2];
  final a = -deg * math.pi / 180;
  final cosA = math.cos(a), sinA = math.sin(a);
  final out = <BillWord>[];
  for (final b in res.blocks) {
    for (final l in b.lines) {
      for (final e in l.elements) {
        final r = e.boundingBox;
        final cx = r.center.dx * cosA - r.center.dy * sinA;
        final cy = r.center.dx * sinA + r.center.dy * cosA;
        // Small angles: the box keeps its size, only its centre moves.
        final hw = r.width / 2, halfH = r.height / 2;
        out.add(
          BillWord(
            e.text,
            page: page,
            left: (cx - hw).round(),
            right: (cx + hw).round(),
            top: (cy - halfH).round(),
            bottom: (cy + halfH).round(),
          ),
        );
      }
    }
  }
  return out;
}
