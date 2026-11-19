import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

// Master plan §4.4 human-error protection on bills: warn (price below cost,
// 10× usual, expired batch) and stop (a date after today).
Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;
  late int ladoo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    ladoo = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Ladoo',
        kind: ItemKind.purchased,
        stockUnit: 'pcs',
        tracking: Tracking.batch,
        gstRate: di(5),
        standardCost: Value(di(10)),
        salePrice: Value(di(15)),
      ),
      const [],
    );
    store = RiekiStore(db);
    while (!store.ready) {
      await settle(20);
    }
    await store.stock.recordCount(ladoo, di(500));
    await settle();
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  SaleDraft bill(int qty, int price, {DateTime? date}) => SaleDraft()
    ..date = date ?? DateTime.now()
    ..lines.add(SaleLineDraft()
      ..itemId = ladoo
      ..qty = di(qty)
      ..unit = 'pcs'
      ..price = di(price)
      ..gstRate = di(5))
    ..paid[PayMode.cash] = di(qty * price);

  test('normal bill: no warnings; below cost and 10× usual are named', () async {
    for (var i = 0; i < 3; i++) {
      await store.salesSvc.post(bill(2, 15));
      await settle();
    }
    expect(store.salesSvc.warnings(store.salesSvc.preview(bill(2, 15)), DateTime.now()), isEmpty);
    expect(
      store.salesSvc.warnings(store.salesSvc.preview(bill(2, 8)), DateTime.now()),
      ['Ladoo: Below cost (cost 10.00/pcs)'],
    );
    expect(
      store.salesSvc.warnings(store.salesSvc.preview(bill(25, 15)), DateTime.now()),
      ['Ladoo: 13× the usual quantity (usually 2)'],
    );
  });

  test('costing off: no below-cost warning', () async {
    await db.update(db.businesses).write(BusinessesCompanion(modules: Value(modulesToText({Module.billing, Module.stock}))));
    await settle();
    expect(store.salesSvc.warnings(store.salesSvc.preview(bill(2, 8)), DateTime.now()), isEmpty);
  });

  test('a discount above half the bill is named', () async {
    final big = bill(4, 15)
      ..discount = di(40)
      ..paid[PayMode.cash] = di(20);
    expect(store.salesSvc.warnings(store.salesSvc.preview(big), DateTime.now()), contains('Discount is 67% of the bill'));
    final small = bill(4, 15)..discount = di(10);
    expect(store.salesSvc.warnings(store.salesSvc.preview(small), DateTime.now()), isEmpty);
  });

  test('a bill dated after today is refused', () async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    await expectLater(
      store.salesSvc.post(bill(1, 15, date: tomorrow)),
      throwsA(isA<ArgumentError>().having((e) => '${e.message}', 'message', contains('after today'))),
    );
  });
}
