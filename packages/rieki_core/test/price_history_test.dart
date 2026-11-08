import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

/// Worked example in docs/03-costing-rules.md R20 (maida, cost per kg).
PricePoint p(int day, String? sup, int qty, String landed, {int seq = 0}) => PricePoint(
      date: DateTime(2026, 10, day),
      supplier: sup,
      billRef: 'B$day',
      stockQty: di(qty),
      landedValue: d(landed),
      seq: seq,
    );

void main() {
  final base = [
    p(20, null, 10, '300', seq: 4), // 30.00/kg, no supplier on the bill
    p(1, 'Mill A', 500, '16000', seq: 1), // 32.00
    p(10, 'Trader B', 100, '3450', seq: 2), // 34.50
    p(20, 'Mill A', 250, '8250', seq: 3), // 33.00, same day, entered first
    p(15, 'Mill A', 0, '0', seq: 9), // zero quantity: ignored
  ];

  test('R20 entries newest first, change vs the purchase before (any supplier)', () {
    final h = PriceHistory.of(base);
    expect([for (final e in h.entries) e.point.unitCost], [di(30), di(33), d('34.5'), di(32)]);
    expect([for (final e in h.entries) e.changePct], [
      Rational(BigInt.from(-100), BigInt.from(11)), // (30−33)/33 = −9.0909…%
      Rational(BigInt.from(-100), BigInt.from(23)), // (33−34.5)/34.5 = −4.3478…%
      d('7.8125'), // (34.5−32)/32
      null,
    ]);
    expect(h.overallChangePct, d('-6.25')); // 32 → 30
    expect(h.latest!.supplier, isNull);
  });

  test('R20 per-supplier summary, cheapest last price first', () {
    final h = PriceHistory.of(base);
    expect([for (final s in h.suppliers) s.supplier], [null, 'Mill A', 'Trader B']);
    final a = h.suppliers[1];
    expect(a.lastCost, di(33));
    expect(a.lastDate, DateTime(2026, 10, 20));
    expect(a.lowest, di(32));
    expect(a.highest, di(33));
    expect(a.average, Rational(BigInt.from(97), BigInt.from(3))); // 24250 / 750 = 32.333…
    expect(a.totalQty, di(750));
    expect(a.times, 2);
    // Latest purchase (30/kg) is already the cheapest.
    expect(h.cheaperElsewhere, isNull);
  });

  test('R20 cheaper elsewhere: saving % against the latest purchase', () {
    final h = PriceHistory.of([...base.where((x) => x.supplier != null), p(25, 'Trader B', 100, '3500')]);
    expect(h.latest!.unitCost, di(35));
    final c = h.cheaperElsewhere!;
    expect(c.summary.supplier, 'Mill A');
    expect(c.savingPct, Rational(BigInt.from(40), BigInt.from(7))); // (35−33)/35 = 5.714…%
    expect(fixed(c.savingPct, 1), '5.7');
  });

  test('one supplier or no purchases', () {
    expect(PriceHistory.of(const []).isEmpty, isTrue);
    expect(PriceHistory.of(const []).overallChangePct, isNull);
    final one = PriceHistory.of([p(1, 'Mill A', 10, '320')]);
    expect(one.entries.single.changePct, isNull);
    expect(one.cheaperElsewhere, isNull);
    expect(one.overallChangePct, isNull);
  });
}
