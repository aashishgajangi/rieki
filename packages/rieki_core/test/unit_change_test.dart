import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

// docs R26 — changing an item's stock unit converts the stock on hand.
void main() {
  final t0 = DateTime(2026, 11, 1);
  var n = 0;
  String id() => 'N${++n}';

  test('99 kg at 1 pcs = 50 g → 1,980 pcs, same value; history kept', () {
    final inv = Inventory();
    inv.receive(itemId: '5', qty: di(100), value: d('34534.547703'), at: t0, lotId: 'A', type: MovementType.adjustmentIn);
    inv.issue(itemId: '5', qty: one, at: t0, type: MovementType.sale);
    final before = inv.onHandValue('5');
    final factor = UnitConverter(Units.parse('pcs'), [ItemConversion(one, Units.parse('pcs'), di(50), Units.parse('g'))])
        .factor(Units.parse('kg'), Units.parse('pcs'));
    expect(factor, di(20));
    final pairs = inv.changeUnit('5', factor, at: t0, newLotId: id);
    expect(pairs, hasLength(1));
    expect(inv.onHand('5'), di(1980));
    expect(inv.onHandValue('5'), before);
    // The ledger only grew: sale and receipt are still there.
    expect(inv.movements.map((m) => m.type), [
      MovementType.adjustmentIn, MovementType.sale, MovementType.unitChangeOut, MovementType.unitChangeIn,
    ]);
    // Later costs come from the converted stock, not the old kg receipt.
    expect(roundMoney(inv.lastUnitCost('5')!), roundMoney(before / di(1980)));
    // Replaying the stored movements gives the same stock.
    final again = Inventory.replay([
      LotInfo(id: 'A', itemId: '5', receivedAt: t0),
      LotInfo(id: pairs.single.$2.id, itemId: '5', receivedAt: t0),
    ], inv.movements);
    expect(again.onHand('5'), di(1980));
    expect(again.onHandValue('5'), before);
  });

  test('each lot keeps its expiry; FEFO still works after the change', () {
    final inv = Inventory();
    inv.receive(itemId: 'm', qty: di(2), value: di(100), at: t0, lotId: 'old', expiry: DateTime(2026, 12, 1));
    inv.receive(itemId: 'm', qty: di(3), value: di(180), at: t0, lotId: 'new', expiry: DateTime(2026, 11, 20));
    final pairs = inv.changeUnit('m', di(1000), at: t0, newLotId: id); // kg → g
    expect([for (final p in pairs) p.$2.expiry], [DateTime(2026, 11, 20), DateTime(2026, 12, 1)]);
    expect(inv.onHand('m'), di(5000));
    final r = inv.issue(itemId: 'm', qty: di(500), at: t0, type: MovementType.sale);
    expect(r.cost, di(30)); // from the lot expiring first: 180 / 3000 g × 500
  });

  test('no stock: nothing written; below zero: refused', () {
    final inv = Inventory();
    expect(inv.changeUnit('x', di(20), at: t0, newLotId: id), isEmpty);
    expect(inv.movements, isEmpty);
    inv.receive(itemId: 'y', qty: one, value: di(10), at: t0, lotId: 'L');
    inv.issue(itemId: 'y', qty: di(2), at: t0, type: MovementType.sale, allowNegative: true);
    expect(() => inv.changeUnit('y', di(20), at: t0, newLotId: id), throwsStateError);
  });

  test('stock report: unit change nets to zero value', () {
    expect(flowOf(MovementType.unitChangeIn), StockFlow.unitChange);
    expect(flowOf(MovementType.unitChangeOut), StockFlow.unitChange);
  });

  test('prices, costs and alert levels move to the new unit', () {
    final c = UnitChange(di(20)); // 1 kg = 20 pcs
    expect(c.qty(di(99)), di(1980));
    expect(c.perUnit(d('453.60')), d('22.68'));
    expect(c.perUnit(d('345.345477')), d('17.267274'));
  });

  group('prices typed including GST (R26a)', () {
    test('typed price comes back exactly on the bill', () {
      for (final rate in [0, 5, 12, 18, 28, 40]) {
        for (final p in ['35', '1', '0.50', '99.99', '453.60', '12345.67']) {
          final ex = priceBeforeGst(d(p), di(rate));
          expect(priceWithGst(ex, di(rate)), d(p), reason: '₹$p at $rate%');
        }
      }
    });

    test('₹35 at 5% → ₹33.333333 before GST', () {
      expect(priceBeforeGst(di(35), di(5)), d('33.333333'));
      expect(priceWithGst(di(35), di(5)), d('36.75'));
    });
  });
}
