import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('flat and percent bill discount', () {
    expect(billDiscountAmount(d('1000'), d('50'), percent: false), d('50'));
    expect(billDiscountAmount(d('999'), d('10'), percent: true), d('99.9'));
    expect(billDiscountAmount(d('333.33'), d('7.5'), percent: true), d('25')); // 24.99975 → 25.00
    expect(() => billDiscountAmount(d('100'), d('101'), percent: false), throwsArgumentError);
    expect(() => billDiscountAmount(d('100'), d('120'), percent: true), throwsArgumentError);
    expect(() => billDiscountAmount(d('100'), d('-1'), percent: false), throwsArgumentError);
  });

  test('shares add up exactly and follow line size', () {
    final s = spreadBillDiscount([d('100'), d('100'), d('100')], d('10'));
    expect(sumOf(s), d('10'));
    expect(s, [d('3.34'), d('3.33'), d('3.33')]);
    final s2 = spreadBillDiscount([d('300'), d('100')], d('40'));
    expect(s2, [d('30'), d('10')]);
    expect(spreadBillDiscount([d('50')], zero), [zero]);
  });

  test('GST is on the discounted price', () {
    // ₹1,000 of sweets at 5% (price excl. GST), 10% off → taxable 900, GST 45.
    final share = spreadBillDiscount([d('1000')], billDiscountAmount(d('1000'), d('10'), percent: true));
    final inv = computeInvoice([SaleLine(name: 'Barfi', qty: d('2'), price: d('500'), gstRate: d('5'), discount: share.first)]);
    expect(inv.taxable, d('900'));
    expect(inv.tax, d('45'));
    expect(inv.grandTotal, d('945'));
    // MRP style (incl. GST): ₹1,050 less ₹105 = ₹945 incl. GST.
    final share2 = spreadBillDiscount([d('1050')], billDiscountAmount(d('1050'), d('10'), percent: true));
    final inv2 = computeInvoice([
      SaleLine(name: 'Barfi', qty: d('2'), price: d('525'), gstRate: d('5'), discount: share2.first, priceIncludesTax: true),
    ]);
    expect(inv2.grandTotal, d('945'));
    expect(inv2.taxable, d('900'));
  });
}
