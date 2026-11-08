import 'dart:typed_data';

import 'package:rieki_core/rieki_core.dart';

import 'pdf_words.dart';

/// On-device OCR of an image (phone only); null where not available.
/// Set by the platform layer (see ocr.dart).
Future<List<BillWord>> Function(Uint8List image)? ocrImage;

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
    words = await ocrImage!(bytes);
  }
  final b = readBill(words, ownGstin: ownGstin);
  if (b.isEmpty) {
    throw BillReadError('No bill details could be read from this file. Try a clearer photo, or enter the bill by hand.');
  }
  return b;
}
