import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late RiekiStore store;
  late int maida, sugar, supplier;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'Test',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
    final bag = [
      ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'bag', toQty: di(50), toUnit: 'kg'),
    ];
    maida = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Maida',
        kind: ItemKind.purchased,
        stockUnit: 'kg',
        tracking: Tracking.batch,
        gstRate: di(5),
        standardCost: Value(di(25)),
      ),
      bag,
    );
    sugar = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Sugar',
        kind: ItemKind.purchased,
        stockUnit: 'kg',
        tracking: Tracking.batch,
        gstRate: di(5),
      ),
      bag,
    );
    supplier = await db.saveSupplier(SuppliersCompanion.insert(name: 'Mill', stateCode: const Value('29')));
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  PurchaseDraft p1() {
    final d = PurchaseDraft()
      ..supplierId = supplier
      ..billNo = 'INV-1'
      ..date = DateTime(2026, 11, 1);
    d.lines.clear();
    d.lines.add(
      PurchaseLineDraft()
        ..itemId = maida
        ..qty = di(10)
        ..unit = 'bag'
        ..rate = di(1500)
        ..gstRate = di(5)
        ..expiry = DateTime(2027, 2, 1),
    );
    d.lines.add(
      PurchaseLineDraft()
        ..itemId = sugar
        ..qty = di(2)
        ..unit = 'bag'
        ..rate = di(2100)
        ..gstRate = di(5),
    );
    d.charges.add(('Freight', di(300)));
    return d;
  }

  test('golden P1 through the app: landed cost saved, recipe cost uses it', () async {
    expect(store.purchasedUnitCost('$maida'), di(25)); // typed cost before any purchase
    final billId = await store.stock.postPurchase(p1());
    await settle();

    final bill = store.purchaseBills.single;
    expect(bill.id, billId);
    expect(fixed(bill.payable, 2), '20460.00');
    expect(bill.interState, isTrue); // supplier in Karnataka, business in Maharashtra

    expect(store.inventory.onHand('$maida'), di(500));
    expect(fixed(store.purchasedUnitCost('$maida')!, 6), '30.468750');
    expect(fixed(store.purchasedUnitCost('$sugar')!, 6), '42.656250');
    expect(store.costSource('$maida'), 'stock average');
    expect(store.nearestExpiry(maida), DateTime(2027, 2, 1));
    expect(store.lastPurchaseLine(maida)!.rate, di(1500));
  });

  test('write-off, physical count and reversal rules', () async {
    final billId = await store.stock.postPurchase(p1());
    await settle();

    // Write off 20 kg maida → cost at its lot cost
    final lost = await store.stock.writeOff(maida, di(20), note: 'rats');
    expect(fixed(lost, 2), '609.38'); // 20 × 30.46875 = 609.375
    await settle();
    expect(store.inventory.onHand('$maida'), di(480));

    // Count finds 470 kg → 10 kg shortage recorded
    expect(await store.stock.recordCount(maida, di(470)), di(-10));
    await settle();
    expect(store.inventory.onHand('$maida'), di(470));

    // Count finds 105 kg sugar → 5 kg excess added at stock average
    expect(await store.stock.recordCount(sugar, di(105)), di(5));
    await settle();
    expect(fixed(store.inventory.onHandValue('$sugar'), 4), fixed(di(105) * d('42.65625'), 4));

    // Bill can't be reversed: its stock is used. Nothing is written.
    final before = store.movements.length;
    await expectLater(store.stock.reversePurchase(billId), throwsArgumentError);
    await settle();
    expect(store.movements.length, before);
    expect(store.purchaseBills.single.reversed, isFalse);
  });

  test('unused bill reverses cleanly; history is kept', () async {
    final billId = await store.stock.postPurchase(p1());
    await settle();
    await store.stock.reversePurchase(billId);
    await settle();
    expect(store.inventory.onHand('$maida'), zero);
    expect(store.movements.length, 4); // 2 receipts + 2 reversals
    expect(store.purchaseBills.single.reversed, isTrue);
    // A reversed bill must not leave its price behind: back to the typed cost.
    expect(store.purchasedUnitCost('$maida'), di(25));
    expect(store.costSource('$maida'), 'typed cost');
  });

  test('stock survives restart: replay from database gives the same numbers', () async {
    await store.stock.postPurchase(p1());
    await store.stock.writeOff(maida, d('12.345'));
    await settle();
    final v1 = store.inventory.onHandValue('$maida');
    final store2 = RiekiStore(db);
    while (!store2.ready) {
      await settle();
    }
    expect(store2.inventory.onHandValue('$maida'), v1);
    expect(store2.inventory.onHand('$maida'), d('487.655'));
    store2.dispose();
  });
}
