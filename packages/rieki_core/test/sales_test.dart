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

  test('R13 returns: proportional, and the last return takes the exact remainder', () {
    // Line: 3 pcs, taxable ₹100.00 → thirds would be 33.33 each (99.99 total)
    Rational share(Rational q, Rational prevQ, Rational prevA) => returnShare(
      lineAmount: di(100),
      soldQty: di(3),
      alreadyReturnedQty: prevQ,
      alreadyReturnedAmount: prevA,
      qty: q,
    );
    final a = share(one, zero, zero);
    final b = share(one, one, a);
    final c = share(one, di(2), a + b);
    expect([fixed(a, 2), fixed(b, 2), fixed(c, 2)], ['33.33', '33.33', '33.34']);
    expect(a + b + c, di(100));
    expect(() => share(di(2), di(2), d('66.66')), throwsArgumentError); // only 1 left
    expect(fixed(share(di(3), zero, zero), 2), '100.00');
  });

  test('per-device series never clash and stay within 16 characters', () {
    final d = DateTime(2026, 11, 9);
    expect(seriesPrefix('INV', ''), 'INV');
    expect(seriesPrefix('INV', 'A'), 'INV-A');
    expect(seriesPrefix('CN', 'B'), 'CN-B');
    final main = invoiceNumber(seriesPrefix('INV', ''), d, 1);
    final helper = invoiceNumber(seriesPrefix('INV', 'A'), d, 1);
    expect(main, 'INV/26-27/0001');
    expect(helper, 'INV-A/26-27/0001');
    expect(helper.length, lessThanOrEqualTo(16));
    // Each series counts on its own: helper bills don't move main's number.
    expect(nextInvoiceSeq([main, helper, 'INV-A/26-27/0002'], 'INV', d), 2);
    expect(nextInvoiceSeq([main, helper, 'INV-A/26-27/0002'], 'INV-A', d), 3);
    expect(() => seriesPrefix('INV', 'AB'), throwsArgumentError);
    expect(() => seriesPrefix('INV', 'a'), throwsArgumentError);
    expect(isDeviceCode('Z'), isTrue);
  });
}
