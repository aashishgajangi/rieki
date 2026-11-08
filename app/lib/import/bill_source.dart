import 'dart:typed_data';

import 'package:image/image.dart' as img;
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

/// Width × height of a JPEG/PNG from its header (no full decode).
(int, int)? photoSize(Uint8List bytes) {
  try {
    final dec = img.findDecoderForData(bytes);
    final info = dec?.startDecode(bytes);
    return info == null ? null : (info.width, info.height);
  } catch (_) {
    return null;
  }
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
    final size = photoSize(bytes);
    final small = size != null && (size.$1 > size.$2 ? size.$1 : size.$2) < 2000;
    final sizeText = size == null ? '' : ' (${size.$1}×${size.$2})';
    if (best!.isEmpty) {
      throw BillReadError(
        small
            ? 'This photo is too small to read$sizeText — WhatsApp shrinks photos. Take the photo with Rieki\'s '
                  'camera, or ask the supplier to send the PDF (or the photo "as document").'
            : 'No bill details could be read from this photo. Take it again: flat, in good light, the whole bill in '
                  'the frame and in focus.',
      );
    }
    if (!best.isComplete) {
      return best.withNotes([
        BillCheck(
          small
              ? 'Small photo$sizeText — WhatsApp shrinks photos, so some numbers may be misread. Check every line, '
                    'or use Rieki\'s camera / the supplier\'s PDF.'
              : 'The photo was hard to read — check every line, or take it again flat and in good light.',
          CheckState.warn,
        ),
      ]);
    }
    return best;
  }
  final b = readBill(words, ownGstin: ownGstin);
  if (b.isEmpty) {
    throw BillReadError('No bill details could be read from this file. Try a clearer photo, or enter the bill by hand.');
  }
  return b;
}
