import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/purchase_returns_service.dart';
import 'package:rieki/data/reports_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;
  late int maida, sugar, supplier;

  Future<void> setUpWith(GstScheme scheme) async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'N',
        type: BusinessType.manufacturer,
        gstScheme: scheme,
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
    supplier = await db.saveSupplier(SuppliersCompanion.insert(name: 'Mill'));
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    // Golden P1 bill: maida 10 bags × 1500, sugar 2 bags × 2100, GST 5%, freight 300
    final p = PurchaseDraft()
      ..supplierId = supplier
      ..date = DateTime.now();
    p.lines
      ..clear()
      ..add(
        PurchaseLineDraft()
          ..itemId = maida
          ..qty = di(10)
          ..unit = 'bag'
          ..rate = di(1500)
          ..gstRate = di(5),
      )
      ..add(
        PurchaseLineDraft()
          ..itemId = sugar
          ..qty = di(2)
          ..unit = 'bag'
          ..rate = di(2100)
          ..gstRate = di(5),
      );
    p.charges.add(('Freight', di(300)));
    await store.stock.postPurchase(p);
    await settle();
  }

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  PurchaseReturnDraft ret(Rational bags) {
    final b = store.purchaseBills.single;
    final l = store.purchaseLines.firstWhere((x) => x.billId == b.id && x.itemId == maida);
    return PurchaseReturnDraft(b.id)..lines[l.id] = (PurchaseReturnLineDraft(l.id)..qty = bags);
  }

  test('R15 regular GST: return 1 bag → refund ₹1,575; freight share ₹23.44 is a loss', () async {
    await setUpWith(GstScheme.regular);
    final p = store.purchaseReturns.preview(ret(one));
    expect(fixed(p.taxable, 2), '1500.00');
    expect(fixed(p.gst, 2), '75.00');
    expect(fixed(p.total, 2), '1575.00');
    expect(fixed(p.stockValue, 4), '1523.4375'); // 50 kg × 30.46875 landed
    expect(fixed(store.purchaseReturns.lossOf(p), 4), '23.4375'); // freight share not refunded
    await store.purchaseReturns.post(ret(one));
    await settle();
    expect(store.debitNotes.single.noteNo, 'DN/${financialYear(DateTime.now())}/0001');
    expect(store.inventory.onHand('$maida'), di(450));
    final month = Period.presets(DateTime.now())[2];
    expect(fixed(store.reports.pnl(month).stockLosses, 2), '23.44');
    final (_, inp) = store.reports.gst(month);
    expect(fixed(inp, 2), '885.00'); // 960 − 75
  });

  test('composition: GST was part of cost, so it is recovered too', () async {
    await setUpWith(GstScheme.composition);
    final p = store.purchaseReturns.preview(ret(one));
    expect(fixed(p.stockValue, 4), '1598.4375'); // 50 × 31.96875
    expect(fixed(store.purchaseReturns.lossOf(p), 4), '23.4375');
  });

  test('cannot return what is no longer in that batch; bill then cannot be reversed', () async {
    await setUpWith(GstScheme.regular);
    await store.stock.writeOff(maida, di(480)); // only 20 kg = 0.4 bag left
    await settle();
    final l = store.purchaseLines.firstWhere((x) => x.itemId == maida);
    expect(store.purchaseReturns.returnableQty(l), d('0.4'));
    expect(() => store.purchaseReturns.preview(ret(one)), throwsArgumentError);
    await store.purchaseReturns.post(ret(d('0.4')));
    await settle();
    expect(store.inventory.onHand('$maida'), zero);
    await expectLater(store.stock.reversePurchase(store.purchaseBills.single.id), throwsArgumentError);
  });

  test('returns of a line in parts add up exactly', () async {
    await setUpWith(GstScheme.regular);
    for (var i = 0; i < 3; i++) {
      await store.purchaseReturns.post(ret(d('3.333')));
      await settle();
    }
    await store.purchaseReturns.post(ret(d('0.001')));
    await settle();
    final lines = store.debitNoteLines;
    expect(sumOf(lines.map((l) => l.taxable)), di(15000));
    expect(sumOf(lines.map((l) => l.gst)), di(750));
    expect(sumOf(lines.map((l) => l.stockQty)), di(500));
    expect(store.inventory.onHand('$maida'), zero);
    expect(store.inventory.onHandValue('$maida'), zero);
  });

  test('R14 opening stock: known cost, not profit; customer opening dues', () async {
    await setUpWith(GstScheme.regular);
    final ghee = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Ghee',
        kind: ItemKind.purchased,
        stockUnit: 'kg',
        tracking: Tracking.batch,
        gstRate: di(12),
      ),
      const [],
    );
    await settle();
    await store.stock.postOpeningStock([
      OpeningLine(ghee)
        ..qty = d('2.5')
        ..unitCost = di(999)
        ..expiry = DateTime(2027, 3, 1),
    ]);
    await settle();
    expect(store.inventory.onHand('$ghee'), d('2.5'));
    expect(store.purchasedUnitCost('$ghee'), di(999));
    final month = Period.presets(DateTime.now())[2];
    final pnl = store.reports.pnl(month);
    expect(pnl.stockLosses, zero);
    expect(pnl.sales, zero);
    expect(store.nearestExpiry(ghee), DateTime(2027, 3, 1));

    final c = await db
        .into(db.customers)
        .insert(
          CustomersCompanion.insert(name: 'Old Dealer', type: CustomerType.business, openingDue: Value(di(4500))),
        );
    await settle();
    expect(store.salesSvc.outstanding(c), di(4500));
  });
}
