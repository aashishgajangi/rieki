import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/returns_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

// Phase 1 step 6, docs R11a: items not kept in stock, and a Billing-only Rieki.
Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;
  late int tiffin, ladoo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'retail'),
    );
    tiffin = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Tiffin service',
        kind: ItemKind.purchased,
        stockUnit: 'pcs',
        tracking: Tracking.none,
        gstRate: di(5),
        standardCost: Value(di(60)),
        salePrice: Value(di(100)),
        trackStock: const Value(false),
      ),
      const [],
    );
    ladoo = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Ladoo box',
        kind: ItemKind.purchased,
        stockUnit: 'pcs',
        tracking: Tracking.none,
        gstRate: di(5),
        standardCost: Value(di(150)),
        salePrice: Value(di(250)),
      ),
      const [],
    );
    store = RiekiStore(db);
    while (!store.ready) {
      await settle(20);
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  SaleDraft bill(int item, int qty, int price) => SaleDraft()
    ..date = DateTime(2026, 11, 18, 12)
    ..lines.add(SaleLineDraft()
      ..itemId = item
      ..qty = di(qty)
      ..unit = 'pcs'
      ..price = di(price)
      ..gstRate = di(5))
    ..paid[PayMode.cash] = di(qty * price);

  test('a non-stock item bills with no stock, costs its own cost, returns put nothing back', () async {
    final id = await store.salesSvc.post(bill(tiffin, 3, 100));
    await settle();
    expect(store.movements, isEmpty);
    final sale = store.sales.single;
    expect(sale.costOfGoods, di(180)); // 3 × ₹60
    final line = store.saleLines.single;
    expect(line.stocked, isFalse);

    await store.returns.post(ReturnDraft(id)
      ..date = DateTime(2026, 11, 18, 13)
      ..lines[line.id] = (ReturnLineDraft(line.id)..qty = one));
    await settle();
    expect(store.movements, isEmpty);
    expect(store.creditNotes.single.restockedCost, zero);
    expect(store.stockItems.map((i) => i.name), ['Ladoo box']);
  });

  test('a non-stock item cannot be bought into stock', () async {
    final pd = PurchaseDraft()
      ..billNo = 'X1'
      ..date = DateTime(2026, 11, 18)
      ..paid = {};
    pd.lines.first
      ..itemId = tiffin
      ..qty = di(5)
      ..unit = 'pcs'
      ..rate = di(60)
      ..gstRate = di(5);
    await expectLater(store.stock.postPurchase(pd), throwsA(isA<ArgumentError>().having((e) => '${e.message}', 'message', contains('not kept in stock'))));
  });

  test('Billing-only (Stock off): bills move no stock, even for stocked items', () async {
    await db.update(db.businesses).write(BusinessesCompanion(modules: Value(modulesToText({Module.billing, Module.credit}))));
    await settle();
    expect(store.uses(Module.stock), isFalse);
    await store.salesSvc.post(bill(ladoo, 2, 250)); // no stock was ever entered
    await settle();
    expect(store.movements, isEmpty);
    expect(store.sales.single.costOfGoods, di(300));
    expect(store.saleLines.single.stocked, isFalse);
  });
}
