import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  leakageTests();
  DateTime day(int n) => DateTime(2026, 10, n);

  Inventory ledger() {
    final inv = Inventory();
    inv.receive(itemId: 'sugar', qty: d('10'), value: d('450'), at: day(1), type: MovementType.opening);
    inv.receive(itemId: 'sugar', qty: d('20'), value: d('960'), at: day(5), ref: 'PB1');
    // period starts day 10
    inv.receive(itemId: 'sugar', qty: d('25'), value: d('1250'), at: day(11), ref: 'PB2');
    final wrong = inv.receive(itemId: 'sugar', qty: d('5'), value: d('300'), at: day(12), ref: 'PB3');
    inv.reverse(inv.movements.firstWhere((m) => m.lotId == wrong.id).seq, at: day(13));
    inv.issue(itemId: 'sugar', qty: d('12'), at: day(14), ref: 'RUN1');
    inv.issue(itemId: 'sugar', qty: d('1.5'), at: day(15), type: MovementType.wastage);
    inv.issue(itemId: 'sugar', qty: d('0.5'), at: day(16), type: MovementType.adjustmentOut);
    inv.receive(itemId: 'barfi', qty: d('40'), value: d('2000'), at: day(14), type: MovementType.productionIn);
    inv.issue(itemId: 'barfi', qty: d('30'), at: day(18), type: MovementType.sale);
    inv.receive(itemId: 'barfi', qty: d('2'), value: d('100'), at: day(19), type: MovementType.returnIn);
    // after the period
    inv.issue(itemId: 'sugar', qty: d('3'), at: day(25));
    // an item with stock but nothing moving in the period
    inv.receive(itemId: 'ghee', qty: d('2'), value: d('1100'), at: day(2));
    return inv;
  }

  test('opening + in − out = closing, per item, to the paisa', () {
    final inv = ledger();
    final s = stockSummary(inv.movements, from: day(10), to: day(20));
    final sugar = s.row('sugar')!;
    expect(sugar.opening.qty, d('30'));
    expect(sugar.opening.value, d('1410'));
    expect(sugar.flow(StockFlow.bought).qty, d('25')); // the cancelled PB3 nets out
    expect(sugar.flow(StockFlow.bought).value, d('1250'));
    expect(sugar.flow(StockFlow.used).qty, d('-12'));
    expect(sugar.flow(StockFlow.wasted).qty, d('-1.5'));
    expect(sugar.flow(StockFlow.countDifference).qty, d('-0.5'));
    expect(sugar.closing.qty, d('41'));
    // Closing matches what the ledger holds at period end.
    final atEnd = Inventory.replay(
      [for (final i in ['sugar', 'barfi', 'ghee']) for (final l in inv.lotsOf(i)) LotInfo(id: l.id, itemId: i, receivedAt: l.receivedAt)],
      inv.movements.where((m) => m.at.isBefore(day(20))),
    );
    for (final r in s.rows) {
      expect(r.closing.qty, atEnd.onHand(r.itemId), reason: r.itemId);
      expect(r.closing.value, atEnd.onHandValue(r.itemId), reason: r.itemId);
    }
    final barfi = s.row('barfi')!;
    expect(barfi.flow(StockFlow.made).qty, d('40'));
    expect(barfi.flow(StockFlow.sold).qty, d('-30'));
    expect(barfi.flow(StockFlow.returnedIn).qty, d('2'));
    expect(barfi.closing.qty, d('12'));
  });

  test('loss is wastage plus count shortage; still items are kept, empty ones dropped', () {
    final inv = ledger();
    final s = stockSummary(inv.movements, from: day(10), to: day(20));
    final sugar = s.row('sugar')!;
    // FIFO: wastage and the count shortage come from the day-5 lot at ₹48/kg.
    expect(sugar.lossValue, d('96'));
    expect(s.lossValue, d('96'));
    expect(s.row('ghee')!.lastMovement, day(2));
    expect(s.row('ghee')!.closing.value, d('1100'));
    expect(s.closingValue, s.openingValue + sumOf(StockFlow.values.map(s.flowValue)));
    // Before anything existed: no rows.
    expect(stockSummary(inv.movements, from: DateTime(2026, 1, 1), to: DateTime(2026, 2, 1)).rows, isEmpty);
  });

  test('a count excess does not hide wastage', () {
    final inv = Inventory();
    inv.receive(itemId: 'a', qty: d('10'), value: d('100'), at: day(1));
    inv.issue(itemId: 'a', qty: d('2'), at: day(2), type: MovementType.wastage);
    inv.receive(itemId: 'a', qty: d('1'), value: d('10'), at: day(3), type: MovementType.adjustmentIn);
    final r = stockSummary(inv.movements, from: day(1), to: day(4)).row('a')!;
    expect(r.flow(StockFlow.countDifference).qty, d('1'));
    expect(r.lossValue, d('20'));
  });
}

void leakageTests() {
  test('slow stock: on hand and not moved for 30 days, most value first', () {
    final inv = Inventory();
    inv.receive(itemId: 'ghee', qty: d('2'), value: d('1100'), at: DateTime(2026, 9, 1));
    inv.receive(itemId: 'kaju', qty: d('1'), value: d('900'), at: DateTime(2026, 8, 1));
    inv.receive(itemId: 'sugar', qty: d('5'), value: d('225'), at: DateTime(2026, 10, 25));
    inv.receive(itemId: 'gone', qty: d('1'), value: d('10'), at: DateTime(2026, 8, 1));
    inv.issue(itemId: 'gone', qty: d('1'), at: DateTime(2026, 8, 2));
    final s = stockSummary(inv.movements, from: DateTime(2026, 10, 1), to: DateTime(2026, 11, 1));
    expect(slowStock(s).map((r) => r.itemId), ['ghee', 'kaju']);
  });

  test('usage variance: extra used, valued at the actual cost', () {
    final v = usageVariance([
      ('ghee', d('1'), d('1.2'), d('660')), // 0.2 kg over at ₹550/kg = ₹110
      ('ghee', d('1'), d('1'), d('550')),
      ('sugar', d('2'), d('1.9'), d('85.5')), // 0.1 under at ₹45 = −₹4.50
    ]);
    expect(v.map((x) => x.itemId), ['ghee', 'sugar']);
    expect(v.first.extra, d('0.2'));
    expect(v.first.extraValue, d('110'));
    expect(v.first.extraPct, d('10'));
    expect(v.first.runs, 2);
    expect(v.last.extraValue, d('-4.5'));
  });
}
