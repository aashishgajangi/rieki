import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

/// R20 from real purchase bills: landed cost per stock unit, reversed bills
/// left out, edited bills counted only as they are now.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;
  late int maida, sugar, mill, other;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'N',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
    maida = await db.saveItem(
      ItemsCompanion.insert(name: 'Maida', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
      const [],
    );
    sugar = await db.saveItem(
      ItemsCompanion.insert(name: 'Sugar', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
      const [],
    );
    mill = await db.saveSupplier(SuppliersCompanion.insert(name: 'Mill', stateCode: const Value('27')));
    other = await db.saveSupplier(SuppliersCompanion.insert(name: 'Other Mill', stateCode: const Value('27')));
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  PurchaseDraft draft(int supplier, int day, String no, List<(int, int, String)> lines, {int freight = 0}) {
    final p = PurchaseDraft()
      ..supplierId = supplier
      ..billNo = no
      ..date = DateTime(2026, 10, day);
    p.lines.clear();
    for (final (item, qty, rate) in lines) {
      p.lines.add(
        PurchaseLineDraft()
          ..itemId = item
          ..qty = di(qty)
          ..unit = 'kg'
          ..rate = d(rate)
          ..gstRate = di(5),
      );
    }
    if (freight > 0) p.charges.add(('Freight', di(freight)));
    return p;
  }

  Future<int> buy(int supplier, int day, String no, List<(int, int, String)> lines, {int freight = 0}) async {
    final id = await store.stock.postPurchase(draft(supplier, day, no, lines, freight: freight));
    await settle();
    return id;
  }

  test('history, supplier summary and cheaper-elsewhere from bills', () async {
    // 100 kg × 30 + ₹200 freight (whole bill) → 3,200 → ₹32/kg (GST claimable, not in cost).
    await buy(mill, 1, 'M1', [(maida, 100, '30')], freight: 200);
    await buy(other, 10, 'O1', [(maida, 50, '34.5'), (sugar, 20, '42')]);
    final wrong = await buy(mill, 20, 'M2', [(maida, 100, '40')]);
    final reversed = await buy(other, 22, 'O2', [(maida, 10, '20')]);
    await store.stock.reversePurchase(reversed);
    await settle();
    // M2 was entered at ₹40 by mistake; corrected to ₹33.
    await store.stock.editPurchase(wrong, draft(mill, 20, 'M2', [(maida, 100, '33')]), reason: 'rate typo');
    await settle();
    await buy(other, 25, 'O3', [(maida, 100, '35')]);

    final h = store.priceHistory(maida);
    expect([for (final e in h.entries) (e.point.billRef, e.point.unitCost)], [
      ('O3', di(35)),
      ('M2', di(33)), // edited value only; ₹40 is gone
      ('O1', d('34.5')),
      ('M1', di(32)),
    ]); // O2 (reversed) is not there
    expect(h.entries[1].changePct, Rational(BigInt.from(-100), BigInt.from(23))); // 34.5 → 33
    expect([for (final s in h.suppliers) store.supplierLabel(s.supplier)], ['Mill', 'Other Mill']);
    expect(h.suppliers.first.average, d('32.5')); // (3200 + 3300) / 200
    expect(h.suppliers.last.average, Rational(BigInt.from(5225), BigInt.from(150))); // (1725 + 3500) / 150 = 34.83…
    final c = h.cheaperElsewhere!;
    expect(store.supplierLabel(c.summary.supplier), 'Mill');
    expect(fixed(c.savingPct, 1), '5.7'); // (35 − 33) / 35

    // Supplier page: items from Other Mill, most recent first, their own history only.
    final items = store.itemsBoughtFrom(other);
    expect([for (final (i, _) in items) i.name], ['Maida', 'Sugar']);
    final (_, mh) = items.first;
    expect([for (final e in mh.entries) e.point.unitCost], [di(35), d('34.5')]);
    expect(fixed(mh.entries.first.changePct!, 2), '1.45'); // 34.5 → 35 at this supplier
    expect(store.itemsBoughtFrom(mill).map((x) => x.$1.name), ['Maida']);
    expect(store.priceHistory(sugar).entries.single.point.unitCost, di(42));
  });
}
