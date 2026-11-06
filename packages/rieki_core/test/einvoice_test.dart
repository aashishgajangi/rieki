import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  final qr = buildTestEInvoiceQr(
    sellerGstin: '27AAPFU0939F1ZV',
    buyerGstin: '29AAGCB7383J1Z4',
    docNo: 'SFM/26-27/1042',
    docDate: '04/11/2026',
    totalValue: '20460.00',
    itemCount: 2,
  );

  test('reads signed e-invoice QR fields exactly', () {
    final e = parseEInvoiceQr(qr);
    expect(e.sellerGstin, '27AAPFU0939F1ZV');
    expect(e.buyerGstin, '29AAGCB7383J1Z4');
    expect(e.docNo, 'SFM/26-27/1042');
    expect(e.docDate, DateTime(2026, 11, 4));
    expect(e.totalValue, d('20460'));
    expect(e.itemCount, 2);
    expect(e.problems, isEmpty);
    expect(e.isCreditNote, isFalse);
  });

  test('total keeps exact digits (no floating point)', () {
    final e = parseEInvoiceQr(buildTestEInvoiceQr(
        sellerGstin: '27AAPFU0939F1ZV',
        buyerGstin: '29AAGCB7383J1Z4',
        docNo: '1',
        docDate: '01/01/2026',
        totalValue: '123456789.07',
        itemCount: 1));
    expect(fixed(e.totalValue!, 2), '123456789.07');
  });

  test('plain JSON variant and credit note', () {
    final e = parseEInvoiceQr(
        '{"SellerGstin":"27AAPFU0939F1ZV","BuyerGstin":"URP","DocNo":"CN-7","DocTyp":"CRN","DocDt":"05-11-2026","TotInvVal":99.5,"ItemCnt":1}');
    expect(e.isCreditNote, isTrue);
    expect(e.docDate, DateTime(2026, 11, 5));
    expect(e.totalValue, d('99.5'));
  });

  test('bad GSTIN in QR is reported', () {
    final e = parseEInvoiceQr(buildTestEInvoiceQr(
        sellerGstin: '27AAPFU0939F1ZX',
        buyerGstin: '29AAGCB7383J1Z4',
        docNo: '1',
        docDate: '01/01/2026',
        totalValue: '10',
        itemCount: 1));
    expect(e.problems.single, contains('Seller GSTIN'));
  });

  test('non e-invoice QR (UPI) gives a clear error', () {
    expect(() => parseEInvoiceQr('upi://pay?pa=shop@upi&pn=Shop'), throwsA(isA<EInvoiceQrError>()));
  });

  test('total comparison: exact, round-off under ₹1, mismatch', () {
    expect(compareTotals(d('20460.00'), d('20460')), TotalMatch.exact);
    expect(compareTotals(d('20459.62'), d('20460')), TotalMatch.roundOff);
    expect(compareTotals(d('20360'), d('20460')), TotalMatch.mismatch);
  });
}
