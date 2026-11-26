import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

// docs R8a: cost went up → the price that keeps the margin, rounded up.
void main() {
  test('bread: cost ₹20.69 → ₹22 at ₹30 (31.02% margin) → ₹32, margin kept', () {
    final s = suggestPriceForCost(
      price: di(30), oldCost: d('20.693061'), newCost: di(22), gstRate: di(5), inclGst: false)!;
    expect(fixed(s.marginBefore, 2), '31.02');
    expect(fixed(s.marginNow, 2), '26.67');
    expect(s.suggested, di(32)); // 22 ÷ (1 − 31.02%) = 31.89 → up to ₹32
    expect(s.marginAfter >= s.marginBefore, isTrue);
  });

  test('prices typed with GST: the customer price is a round rupee', () {
    // ₹475/kg incl. 5% (452.380952 before GST), cost ₹400 → ₹420.
    final price = priceBeforeGst(di(475), di(5));
    final s = suggestPriceForCost(price: price, oldCost: di(400), newCost: di(420), gstRate: di(5), inclGst: true)!;
    expect(s.shownNow, di(475));
    // margin 11.58%: 420 ÷ 0.8842 = 475.0 before GST → ₹498.75 → ₹499 incl.
    expect(s.shownSuggested, di(499));
    expect(s.suggested, priceBeforeGst(di(499), di(5)));
    expect(priceWithGst(s.suggested, di(5)), di(499)); // comes back exactly
    expect(s.marginAfter >= s.marginBefore, isTrue);
  });

  test('nothing to suggest', () {
    Rational? sug(String price, String oldC, String newC) => suggestPriceForCost(
        price: d(price), oldCost: d(oldC), newCost: d(newC), gstRate: di(5), inclGst: false)?.suggested;
    expect(sug('30', '22', '20'), isNull); // cost went down
    expect(sug('30', '22', '22'), isNull); // no change
    expect(sug('30', '30', '32'), isNull); // no margin to keep
    expect(sug('30', '35', '36'), isNull); // already at a loss
    expect(sug('100', '50', '50.4'), isNull); // margin 50% → 49.6%: under 1 point
    expect(sug('100', '50', '51'), d('102')); // 1 point: suggested
  });

  test('the margin is never cut by rounding, for many prices and costs', () {
    for (var price = 20; price <= 520; price += 37) {
      for (final gst in [0, 5, 12, 18]) {
        for (final rise in ['1.07', '1.13', '1.333', '2.5']) {
          final p = priceBeforeGst(di(price), di(gst));
          final oldCost = p * d('0.7');
          final s = suggestPriceForCost(price: p, oldCost: oldCost, newCost: oldCost * d(rise), gstRate: di(gst), inclGst: true);
          if (s == null) continue;
          expect(s.marginAfter >= s.marginBefore, isTrue, reason: '₹$price $gst% ×$rise');
          expect(s.shownSuggested.isInteger, isTrue);
          expect(priceWithGst(s.suggested, di(gst)), s.shownSuggested);
        }
      }
    }
  });
}
