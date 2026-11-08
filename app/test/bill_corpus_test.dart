import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/import/pdf_words.dart';
import 'package:rieki_core/rieki_core.dart';

import 'support/bill_corpus.dart';
import 'support/invoice_pdf.dart';

/// Every sample bill layout read from its PDF text layer (R21).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  usePdfiumForTests();
  for (final s in sampleBills) {
    test('PDF: ${s.name}', () async {
      final words = await pdfWords(await s.pdf());
      final b = readBill(words, ownGstin: ownGstin);
      expect(compareBill(s, b), isEmpty, reason: '${b.lines}\n${b.checks}\n${groupLines(words).take(14).join('\n')}');
    });
  }
}
