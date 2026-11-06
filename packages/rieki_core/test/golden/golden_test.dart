// GOLDEN CASES — expected values are hand-verified by the business owner and
// documented in docs/03-costing-rules.md. NEVER change an expected value to
// make a test pass. If one looks wrong, stop and ask the owner.
import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

import '../support.dart';

void main() {
  group('R2 landed cost', () {
    PurchaseBill bill(GstScheme scheme) => PurchaseBill(
          scheme: scheme,
          lines: [
            PurchaseLine(
                itemId: 'maida',
                qty: di(10),
                unit: bag,
                rate: di(1500),
                gstRate: di(5),
                converter: bag50kg),
            PurchaseLine(
                itemId: 'sugar',
                qty: di(2),
                unit: bag,
                rate: di(2100),
                gstRate: di(5),
                converter: bag50kg),
          ],
          charges: [PurchaseCharge('Freight', di(300))],
        );

    test('P1 regular scheme: GST excluded from cost', () {
      final r = computeLandedCost(bill(GstScheme.regular));
      expect(fixed(r.lines[0].landedUnitCost, 6), '30.468750');
      expect(fixed(r.lines[1].landedUnitCost, 6), '42.656250');
      expect(fixed(r.payable, 2), '20460.00');
    });

    test('P2 composition scheme: GST included in cost', () {
      final r = computeLandedCost(bill(GstScheme.composition));
      expect(fixed(r.lines[0].landedUnitCost, 6), '31.968750');
      expect(fixed(r.lines[1].landedUnitCost, 6), '44.756250');
    });
  });

  test('V1 FIFO issue across two lots', () {
    final inv = Inventory();
    inv.receive(itemId: 'maida', qty: di(100), value: di(3000), at: day(1));
    inv.receive(itemId: 'maida', qty: di(50), value: di(1650), at: day(2));
    expect(fixed(inv.averageCost('maida')!, 2), '31.00');
    final r = inv.issue(itemId: 'maida', qty: di(120), at: day(3));
    expect(fixed(r.cost, 2), '3660.00');
    expect(fixed(inv.onHand('maida'), 3), '30.000');
    expect(fixed(inv.onHandValue('maida'), 2), '990.00');
  });

  group('R5 formula cost', () {
    test('F1 dough', () {
      final c = FormulaCoster(bakeryCatalog()).cost(bakeryCatalog().dough);
      expect(fixed(c.total, 2), '467.72');
      expect(fixed(c.unitCost, 4), '29.2327');
    });

    test('F2 bread loaf with dough as a sub-recipe', () {
      final cat = bakeryCatalog();
      final c = FormulaCoster(cat).cost(cat.bread);
      expect(fixed(c.total, 2), '827.72');
      expect(fixed(c.unitCost, 4), '20.6931');
    });
  });

  group('R7/R8 pricing and overheads', () {
    final cat = bakeryCatalog();
    final loafCost = FormulaCoster(cat).cost(cat.bread).unitCost;

    test('PR1 margin, markup, rounding, online channel', () {
      final byMargin = priceForMargin(loafCost, di(30));
      expect(fixed(byMargin, 6), '29.561516');
      final rounded = PriceRounding(di(1)).apply(byMargin);
      expect(fixed(rounded, 2), '30.00');
      expect(fixed(marginPctOf(rounded, loafCost), 2), '31.02');
      expect(fixed(PriceRounding(di(1)).apply(priceForMarkup(loafCost, di(30))), 2),
          '27.00');
      expect(
          fixed(channelPrice(byMargin, commissionPct: di(25), fee: di(5)), 6),
          '46.082021');
    });

    test('O1 overhead, full cost, contribution, break-even', () {
      final rate = overheadRate([
        OverheadPool('Rent', di(30000)),
        OverheadPool('Salaries', di(60000)),
        OverheadPool('Electricity', di(10000)),
      ], di(5000));
      expect(fixed(rate, 2), '20.00');
      final perLoaf = rate * d('0.4');
      expect(fixed(loafCost + perLoaf, 4), '28.6931');
      expect(fixed(di(30) - loafCost, 4), '9.3069');
      expect(breakEvenUnits(di(100000), di(30), loafCost), BigInt.from(10745));
    });
  });

  test('G1 GST invoice intra-state with round-off', () {
    final inv = computeInvoice([
      SaleLine(name: 'Bread', qty: di(3), price: di(30), gstRate: di(5)),
      SaleLine(name: 'Cake', qty: di(2), price: d('45.50'), gstRate: di(12)),
      SaleLine(
          name: 'Cookies (MRP)',
          qty: di(1),
          price: di(50),
          gstRate: di(5),
          priceIncludesTax: true),
    ]);
    expect([for (final l in inv.lines) fixed(l.cgst, 2)], ['2.25', '5.46', '1.19']);
    expect(fixed(inv.lines[2].taxable, 2), '47.62');
    expect(fixed(inv.beforeRoundOff, 2), '246.42');
    expect(fixed(inv.roundOff, 2), '-0.42');
    expect(fixed(inv.grandTotal, 2), '246.00');
  });

  test('RO1 reorder suggestion', () {
    final a = reorderAdvice(
        avgDailyUsage: di(40), onHand: di(150), leadDays: 3, safetyDays: 2, coverDays: 7);
    expect(fixed(a.reorderPoint, 0), '200');
    expect(fixed(a.suggestedQty, 0), '330');
  });
}
