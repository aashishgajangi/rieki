import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

import 'support.dart';

List<LotInfo> infoOf(Inventory inv, List<String> items) => [
      for (final i in items)
        for (final l in inv.lotsOf(i))
          LotInfo(id: l.id, itemId: l.itemId, receivedAt: l.receivedAt, expiry: l.expiry),
    ];

void expectSame(Inventory a, Inventory b, List<String> items) {
  for (final i in items) {
    expect(b.onHand(i), a.onHand(i), reason: 'onHand $i');
    expect(b.onHandValue(i), a.onHandValue(i), reason: 'value $i');
    expect(b.averageCost(i), a.averageCost(i), reason: 'avg $i');
    expect(b.lastUnitCost(i), a.lastUnitCost(i), reason: 'last $i');
    expect([for (final l in b.lotsOf(i)) '${l.id}:${l.remainingQty}:${l.remainingValue}'],
        [for (final l in a.lotsOf(i)) '${l.id}:${l.remainingQty}:${l.remainingValue}']);
  }
  expect(b.lastSeq, a.lastSeq);
}

void main() {
  test('replay equals live state', () {
    final a = Inventory();
    a.receive(itemId: 'maida', qty: di(100), value: di(3000), at: day(1));
    a.receive(itemId: 'maida', qty: di(50), value: di(1650), at: day(2));
    a.receive(itemId: 'milk', qty: di(10), value: di(500), at: day(1), expiry: day(20));
    a.receive(itemId: 'milk', qty: di(10), value: di(600), at: day(2), expiry: day(10));
    final i1 = a.issue(itemId: 'maida', qty: di(120), at: day(3));
    a.issue(itemId: 'milk', qty: di(5), at: day(3));
    a.reverse(i1.movements.first.seq, at: day(4));
    a.issue(itemId: 'maida', qty: d('33.333'), at: day(5), type: MovementType.wastage);
    // negative stock, then settled by a later receipt
    a.receive(itemId: 'oil', qty: di(5), value: di(750), at: day(1));
    a.issue(itemId: 'oil', qty: di(7), at: day(2), allowNegative: true);
    a.receive(itemId: 'oil', qty: di(10), value: di(1600), at: day(3));
    a.receive(itemId: 'salt', qty: di(10), value: di(200), at: day(1), type: MovementType.adjustmentIn);

    const items = ['maida', 'milk', 'oil', 'salt'];
    final b = Inventory.replay(infoOf(a, items), a.movements);
    expectSame(a, b, items);

    // Both continue identically.
    final ca = a.issue(itemId: 'maida', qty: di(40), at: day(6)).cost;
    final cb = b.issue(itemId: 'maida', qty: di(40), at: day(6)).cost;
    expect(cb, ca);
    expect(b.movements.last.seq, a.movements.last.seq);
  });

  test('adjustment-in does not change last purchase cost (docs R4)', () {
    final inv = Inventory();
    inv.receive(itemId: 'x', qty: di(10), value: di(100), at: day(1));
    inv.receive(itemId: 'x', qty: di(1), value: di(50), at: day(2), type: MovementType.adjustmentIn);
    expect(inv.lastUnitCost('x'), di(10));
  });

  test('reversed purchase does not leave its price as "last purchase cost"', () {
    final inv = Inventory();
    inv.receive(itemId: 'x', qty: di(10), value: di(1000), at: day(1)); // ₹100
    final wrong = inv.receive(itemId: 'x', qty: di(10), value: di(5000), at: day(2)); // ₹500 typo
    expect(inv.lastUnitCost('x'), di(500));
    final seq = inv.movements.lastWhere((m) => m.lotId == wrong.id).seq;
    inv.reverse(seq, at: day(3));
    expect(inv.lastUnitCost('x'), di(100));
    // same after replay
    final b = Inventory.replay(infoOf(inv, ['x']), inv.movements);
    expect(b.lastUnitCost('x'), di(100));
  });

  test('endless quantities (10 ÷ 0.98) are stored exactly as calculated', () {
    final a = Inventory();
    a.receive(itemId: 'm', qty: d('10.204082'), value: d('306.12'), at: day(1));
    a.issue(itemId: 'm', qty: di(10) / d('0.98'), at: day(2)); // 10.2040816…
    // what the database would store (6 dp) replays to the same state
    final stored = [
      for (final m in a.movements)
        StockMovement(
          seq: m.seq,
          itemId: m.itemId,
          lotId: m.lotId,
          type: m.type,
          qty: roundTo(m.qty, qtyScale),
          value: roundTo(m.value, unitCostScale),
          at: m.at,
        ),
    ];
    final b = Inventory.replay(infoOf(a, ['m']), stored);
    expect(b.onHand('m'), a.onHand('m'));
    expect(b.onHandValue('m'), a.onHandValue('m'));
    expect(a.onHand('m'), zero);
    expect(a.onHandValue('m'), zero); // no value stranded in an empty lot
  });

  test('opening stock: known cost for planning, replays, and is inbound', () {
    final inv = Inventory();
    inv.receive(itemId: 'g', qty: d('2.5'), value: d('2497.50'), at: day(1), type: MovementType.opening);
    expect(inv.onHand('g'), d('2.5'));
    expect(inv.lastUnitCost('g'), d('999'));
    inv.issue(itemId: 'g', qty: d('2.5'), at: day(2));
    expect(inv.lastUnitCost('g'), d('999')); // still known after stock is used up
    final b = Inventory.replay(infoOf(inv, ['g']), inv.movements);
    expect(b.onHand('g'), zero);
    expect(b.lastUnitCost('g'), d('999'));
  });

  test('replay order follows seq, not list order', () {
    final a = Inventory();
    a.receive(itemId: 'x', qty: di(10), value: di(100), at: day(1));
    a.issue(itemId: 'x', qty: di(4), at: day(2));
    final b = Inventory.replay(infoOf(a, ['x']), a.movements.reversed);
    expectSame(a, b, ['x']);
  });
}
