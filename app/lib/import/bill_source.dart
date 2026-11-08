import 'dart:typed_data';

import 'package:rieki_core/rieki_core.dart';

import 'pdf_words.dart';

/// On-device OCR of an image (phone only); null where not available.
/// Set by the platform layer (see ocr.dart). [variant] 0 is the photo as
/// taken; higher variants are cleaned-up copies (contrast, size, sharpness)
/// for poor photos.
Future<List<BillWord>> Function(Uint8List image, {int variant})? ocrImage;

/// How many readings of a photo to try (original + cleaned-up copies).
const ocrVariants = 3;

/// OCR of a scanned PDF (pages rendered to images, then OCR); null where
/// not available.
Future<List<BillWord>> Function(Uint8List pdf)? ocrPdf;

class BillReadError implements Exception {
  final String message;
  BillReadError(this.message);
  @override
  String toString() => message;
}

bool isPdfName(String name) => name.toLowerCase().endsWith('.pdf');

/// Reads a purchase bill from a PDF or an image, offline (docs R21).
Future<ReadBill> readBillFile(Uint8List bytes, String name, {String? ownGstin}) async {
  List<BillWord> words;
  if (isPdfName(name)) {
    try {
      words = await pdfWords(bytes);
    } on PdfReadError catch (e) {
      throw BillReadError(e.message);
    }
    // A scanned PDF has (almost) no text layer.
    if (words.length < 8) {
      if (ocrPdf == null) {
        throw BillReadError(
          'This PDF is a scanned picture, not text. Open it on the phone to read it with the camera text reader, '
          'or enter the bill by hand.',
        );
      }
      words = await ocrPdf!(bytes);
    }
  } else {
    if (ocrImage == null) {
      throw BillReadError('Photos of bills can be read on the phone. On this computer, use a PDF bill.');
    }
    // Read the photo as taken; if it does not fully add up, read cleaned-up
    // copies and keep the reading that checks out best (docs R21).
    ReadBill? best;
    for (var v = 0; v < ocrVariants; v++) {
      final b = readBill(await ocrImage!(bytes, variant: v), ownGstin: ownGstin);
      if (best == null || b.score > best.score) best = b;
      if (b.isComplete) break;
    }
    if (best!.isEmpty) {
      throw BillReadError(
        'No bill details could be read from this photo. Take it again: flat, in good light, the whole bill in '
        'the frame and in focus.',
      );
    }
    return best;
  }
  final b = readBill(words, ownGstin: ownGstin);
  if (b.isEmpty) {
    throw BillReadError('No bill details could be read from this file. Try a clearer photo, or enter the bill by hand.');
  }
  return b;
}
