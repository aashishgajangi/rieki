import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/reports_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/export/accounts_export.dart';
import 'package:rieki/export/xlsx.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

/// R22: stock classes, audits per class, closing stock grouped by class.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;
  late int maida, pouch, dough, bread, biscuits, newItem;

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
    Future<int> item(String n, ItemKind k, {String cat = '', String? cost, String? price}) => db.saveItem(
      ItemsCompanion.insert(
        name: n,
        kind: k,
        stockUnit: 'kg',
        tracking: Tracking.none,
        gstRate: di(5),
        category: Value(cat),
        standardCost: Value(cost == null ? null : d(cost)),
        salePrice: Value(price == null ? null : d(price)),
      ),
      const [],
    );
    maida = await item('Maida', ItemKind.purchased, cost: '30');
    pouch = await item('Bread pouch', ItemKind.purchased, cat: 'Packing material', cost: '2');
    dough = await item('Dough', ItemKind.manufactured, cost: '35');
    bread = await item('Bread', ItemKind.manufactured, price: '60', cost: '40');
    biscuits = await item('Biscuits', ItemKind.purchased, price: '20', cost: '15');
    newItem = await item('Cocoa', ItemKind.purchased); // no cost yet
    final fDough = await db.createFormula(dough, one, 'kg');
    await db.addFormulaLine(fDough, maida, d('0.8'), 'kg');
    final fBread = await db.createFormula(bread, one, 'kg');
    await db.addFormulaLine(fBread, dough, one, 'kg');
    await db.addFormulaLine(fBread, pouch, di(2), 'kg');
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  StockClass cls(int id) => store.stockClassOfItem(store.item(id)!);

  test('automatic classes from how items are used; owner override wins', () async {
    expect(cls(maida), StockClass.rawMaterial);
    expect(cls(pouch), StockClass.packing);
    expect(cls(dough), StockClass.semiFinished);
    expect(cls(bread), StockClass.finished);
    expect(cls(biscuits), StockClass.traded);
    expect(cls(newItem), StockClass.rawMaterial);
    await db.saveItem(ItemsCompanion(id: Value(biscuits), stockClass: const Value(StockClass.finished)), const []);
    await settle();
    expect(cls(biscuits), StockClass.finished);
  });

  test('audit: several counts saved together; shortages and extras in history', () async {
    await store.stock.recordCount(maida, di(100)); // book 100 kg at ₹30
    await store.stock.recordCount(bread, di(20)); // 20 kg at ₹40
    await settle();
    final diff = await store.stock.recordCounts({maida: di(97), bread: di(21)}, note: 'Stock count · test');
    await settle();
    expect(diff, {maida: di(-3), bread: di(1)});
    expect(store.inventory.onHand('$maida'), di(97));
    expect(store.inventory.onHandValue('$maida'), di(2910)); // 97 × 30
    expect(store.inventory.onHand('$bread'), di(21));
    expect(store.movements.where((m) => m.note == 'Stock count · test').length, 2);
  });

  test('audit is all or nothing: one item without a cost → nothing saved', () async {
    await store.stock.recordCount(maida, di(100));
    await settle();
    await expectLater(
      store.stock.recordCounts({maida: di(90), newItem: di(5)}), // cocoa: extra stock, no cost known
      throwsA(isA<MissingCost>()),
    );
    await settle();
    expect(store.inventory.onHand('$maida'), di(100)); // maida not changed either
    expect(store.inventory.onHand('$newItem'), zero);
  });

  test('closing stock grouped by class; subtotals add up to the total', () async {
    await store.stock.recordCounts({maida: di(100), pouch: d('2.5'), dough: di(4), bread: di(20), biscuits: di(10)});
    await settle();
    final today = DateTime.now();
    final x = AccountsExport(store, Period('t', DateTime(today.year, today.month), today.add(const Duration(days: 1))));
    expect(x.closingByClass, [
      (StockClass.rawMaterial, di(3000)),
      (StockClass.packing, di(5)),
      (StockClass.semiFinished, di(140)),
      (StockClass.finished, di(800)),
      (StockClass.traded, di(150)),
    ]);
    expect(sumOf(x.closingByClass.map((e) => e.$2)), sumOf(x.closingStock.map((e) => roundMoney(e.$3))));
    // The sheet: class headings and subtotals.
    final file = buildXlsx(x.sheets());
    expect(file.length, greaterThan(1000));
  });

  test('v15 → v16: stock class column added (automatic for all items)', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_v16');
    final f = File('${dir.path}/r.sqlite');
    var d1 = AppDatabase(NativeDatabase(f));
    await d1.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    await d1.saveItem(
      ItemsCompanion.insert(name: 'Maida', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
      const [],
    );
    await d1.customStatement('ALTER TABLE items DROP COLUMN stock_class');
    await d1.customStatement('PRAGMA user_version = 15');
    await d1.close();
    d1 = AppDatabase(NativeDatabase(f));
    final s2 = RiekiStore(d1);
    while (!s2.ready) {
      await settle();
    }
    expect(s2.items.single.stockClass, isNull);
    expect(s2.stockClassOfItem(s2.items.single), StockClass.rawMaterial);
    s2.dispose();
    await d1.close();
    dir.deleteSync(recursive: true);
  });
}
