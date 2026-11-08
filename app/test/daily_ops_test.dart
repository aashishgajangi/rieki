import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/billing/invoice_pdf.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await loadSampleBakery(db);
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'Sai Bakers',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  int id(String name) => store.items.firstWhere((i) => i.name == name).id;

  Future<void> buy(Map<String, String> qty) async {
    final p = PurchaseDraft()..date = DateTime.now().subtract(const Duration(days: 40));
    p.lines.clear();
    for (final e in qty.entries) {
      p.lines.add(
        PurchaseLineDraft()
          ..itemId = id(e.key)
          ..qty = d(e.value)
          ..unit = store.item(id(e.key))!.stockUnit
          ..rate = di(10)
          ..gstRate = di(5),
      );
    }
    await store.stock.postPurchase(p);
    await settle();
  }

  test('batches possible counts dough that can be made from its recipe', () async {
    // Dough needs maida 10/0.98 kg, sugar .8, yeast .2, salt .15, oil .5 l, water 4.39 l per batch.
    await buy({
      'Maida': '35',
      'Sugar': '10',
      'Yeast': '1',
      'Salt': '5',
      'Refined oil': '5',
      'Water': '50',
      'Bread pouch': '200',
    });
    final dough = store.formulaForItem(id('Bread dough'))!;
    final dc = store.capacity(dough)!;
    expect(dc.batches, BigInt.from(3)); // maida 35 / 10.204 = 3.43
    expect(store.linesOf(dough.id)[dc.limitingLine!].itemId, id('Maida'));
    final bread = store.formulaForItem(id('Bread loaf 400 g'))!;
    final bc = store.capacity(bread)!;
    expect(bc.batches, BigInt.from(3)); // 3 doughs → 3 bread batches; pouches allow 5
  });

  test('low stock: owner minimum and automatic from 30 days of usage', () async {
    await buy({'Maida': '100', 'Sugar': '100'});
    final maida = id('Maida');
    await (db.update(db.items)..where((i) => i.id.equals(maida))).write(ItemsCompanion(minStock: Value(di(120))));
    await settle();
    final r = store.reorderInfo(maida)!;
    expect(r.low, isTrue);
    expect(r.source, 'your minimum');
    expect(r.suggest, di(140)); // top up to 2 × minimum
    expect(store.lowStockItems.map((i) => i.id), contains(maida));

    // Sugar: 3 kg/day for 30 days via write-offs dated in the past → auto level
    final sugar = id('Sugar');
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    for (var day = 30; day >= 1; day--) {
      final r2 = inv.issue(
        itemId: '$sugar',
        qty: di(3),
        at: DateTime.now().subtract(Duration(days: day)).add(const Duration(hours: 1)),
        type: MovementType.consumption,
      );
      for (final m in r2.movements) {
        await db
            .into(db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                id: Value(m.seq),
                itemId: sugar,
                lotId: Value(m.lotId),
                type: m.type,
                qty: m.qty,
                value: m.value,
                at: m.at,
              ),
            );
      }
    }
    await settle();
    final a = store.reorderInfo(sugar)!;
    expect(a.source, 'based on usage');
    expect(a.level, di(12)); // 3/day × (2 lead + 2 safety)
    expect(a.low, isTrue); // 10 kg left
    expect(a.suggest, di(23)); // 3 × 11 − 10
  });

  test('UPI pay link carries exact amount and bill', () {
    expect(
      upiPayLink('sai@okicici', 'Sai Bakers', d('1260'), 'INV/26-27/0001'),
      'upi://pay?pa=sai%40okicici&pn=Sai%20Bakers&am=1260.00&cu=INR&tn=Bill%20INV%2F26-27%2F0001',
    );
  });

  test('v8 → v9 upgrade adds contact fields and minimum stock', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_v9');
    final f = File('${dir.path}/r.sqlite');
    var d1 = AppDatabase(NativeDatabase(f));
    await d1.saveBusiness(
      BusinessesCompanion.insert(
        name: 'N',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
    for (final c in ['address', 'phone', 'email', 'upi_id', 'invoice_note']) {
      await d1.customStatement('ALTER TABLE businesses DROP COLUMN $c');
    }
    await d1.customStatement('ALTER TABLE items DROP COLUMN min_stock');
    await d1.customStatement('PRAGMA user_version = 8');
    await d1.close();
    d1 = AppDatabase(NativeDatabase(f));
    final b = await d1.select(d1.businesses).getSingle();
    expect(b.address, '');
    expect(b.upiId, '');
    await d1.close();
    dir.deleteSync(recursive: true);
  });
}
