import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('financial year April–March', () {
    expect(financialYear(DateTime(2026, 11, 6)), '26-27');
    expect(financialYear(DateTime(2027, 3, 31)), '26-27');
    expect(financialYear(DateTime(2027, 4, 1)), '27-28');
    expect(financialYear(DateTime(2099, 12, 1)), '99-00');
  });

  test('invoice numbers: sequential per FY, cancelled ones still count', () {
    expect(invoiceNumber('INV', DateTime(2026, 11, 6), 1), 'INV/26-27/0001');
    final used = ['INV/26-27/0001', 'INV/26-27/0002', 'INV/25-26/0040', 'B2B/26-27/0009'];
    expect(nextInvoiceSeq(used, 'INV', DateTime(2026, 12, 1)), 3);
    expect(nextInvoiceSeq(used, 'INV', DateTime(2027, 4, 1)), 1); // new FY restarts
    expect(nextInvoiceSeq(used, 'B2B', DateTime(2026, 12, 1)), 10);
  });

  test('profit uses taxable value, not GST-inclusive total', () {
    // 80 ladoos sold at ₹15 + 5% GST; cost ₹10.094125 each
    final inv = computeInvoice([SaleLine(name: 'Ladoo', qty: di(80), price: di(15), gstRate: di(5))]);
    final p = SaleProfit(inv.taxable, di(80) * d('10.094125'));
    expect(fixed(inv.grandTotal, 2), '1260.00');
    expect(fixed(p.grossProfit, 2), '392.47'); // 1200 − 807.53
    expect(fixed(p.marginPct!, 2), '32.71');
  });

  test('credit part of a bill', () {
    expect(creditPart(d('1260'), [d('500'), d('260')]), d('500'));
    expect(() => creditPart(d('100'), [d('150')]), throwsArgumentError);
  });

  test('amount in words, Indian system', () {
    expect(amountInWords(d('1260')), 'Rupees One Thousand Two Hundred Sixty Only');
    expect(amountInWords(d('2887.50')), 'Rupees Two Thousand Eight Hundred Eighty Seven and Fifty Paise Only');
    expect(amountInWords(d('12345678')), 'Rupees One Crore Twenty Three Lakh Forty Five Thousand Six Hundred Seventy Eight Only');
    expect(amountInWords(d('100000')), 'Rupees One Lakh Only');
    expect(amountInWords(zero), 'Rupees Zero Only');
  });

  test('channel commission: % of value before GST + fixed fee per bill', () {
    expect(channelCommission(di(1200), pct: d('18.5'), feePerBill: di(10)), di(232));
    expect(channelCommission(d('99.99'), pct: di(15)), d('15.00'));
    expect(channelCommission(di(500)), zero);
  });
}
