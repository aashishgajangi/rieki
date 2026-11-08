import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/purchase_returns_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;
  late int maida, mill;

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
      ItemsCompanion.insert(
        name: 'Maida',
        kind: ItemKind.purchased,
        stockUnit: 'kg',
        tracking: Tracking.none,
        gstRate: di(5),
      ),
      const [],
    );
    mill = await db.saveSupplier(SuppliersCompanion.insert(name: 'Mill', openingDue: Value(di(2000))));
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  PurchaseDraft bill({int? supplier, Map<PayMode, Rational>? paid}) {
    final p = PurchaseDraft()
      ..supplierId = supplier
      ..date = DateTime.now()
      ..paid = paid;
    p.lines
      ..clear()
      ..add(
        PurchaseLineDraft()
          ..itemId = maida
          ..qty = di(100)
          ..unit = 'kg'
          ..rate = di(30)
          ..gstRate = di(5),
      );
    return p; // payable 3,150
  }

  test('R16 credit purchase, part payment, returns adjusted vs refunded', () async {
    expect(store.payables.outstanding(mill), di(2000)); // opening due
    final id = await store.stock.postPurchase(bill(supplier: mill, paid: {PayMode.upi: di(1000)}));
    await settle();
    expect(store.payables.paidOnBill(id), di(1000));
    expect(store.payables.outstanding(mill), di(4150)); // 2000 + 3150 − 1000
    await store.payables.pay(mill, di(1150), PayMode.bank);
    await settle();
    expect(store.payables.outstanding(mill), di(3000));

    final line = store.purchaseLines.single;
    await store.purchaseReturns.post(
      PurchaseReturnDraft(id)
        ..settlement = 'adjust'
        ..lines[line.id] = (PurchaseReturnLineDraft(line.id)..qty = di(10)),
    ); // 300 + 15
    await settle();
    expect(store.payables.outstanding(mill), di(2685));
    await store.purchaseReturns.post(
      PurchaseReturnDraft(id)
        ..settlement = 'refund'
        ..lines[line.id] = (PurchaseReturnLineDraft(line.id)..qty = di(10)),
    );
    await settle();
    expect(store.payables.outstanding(mill), di(2685)); // refunded in money: dues unchanged
  });

  test('default is paid in full; cash purchase cannot be on credit; overpay refused', () async {
    await store.stock.postPurchase(bill(supplier: mill));
    await settle();
    expect(store.payables.outstanding(mill), di(2000));
    await expectLater(store.stock.postPurchase(bill(paid: {})), throwsArgumentError);
    await expectLater(
      store.stock.postPurchase(bill(supplier: mill, paid: {PayMode.cash: di(5000)})),
      throwsArgumentError,
    );
    await settle();
    expect(store.purchaseBills.length, 1);
  });

  test('reversing a bill cancels its payments; cancelled payment restores dues', () async {
    final id = await store.stock.postPurchase(bill(supplier: mill, paid: {PayMode.cash: di(500)}));
    await settle();
    await store.stock.reversePurchase(id);
    await settle();
    expect(store.payables.outstanding(mill), di(2000));
    final pid = await store.payables.pay(mill, di(700), PayMode.cash);
    await settle();
    expect(store.payables.outstanding(mill), di(1300));
    await store.payables.cancelPayment(pid);
    await settle();
    expect(store.payables.outstanding(mill), di(2000));
  });

  test('v11 → v12: existing bills are marked "assumed paid" so nothing shows as owed', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_v12');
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
    final sup = await d1.saveSupplier(SuppliersCompanion.insert(name: 'Old Mill'));
    await d1
        .into(d1.purchaseBills)
        .insert(
          PurchaseBillsCompanion.insert(
            supplierId: Value(sup),
            billDate: DateTime(2026, 11, 1),
            gstScheme: GstScheme.regular,
            taxable: di(1000),
            gst: di(50),
            charges: zero,
            payable: di(1050),
          ),
        );
    await d1.customStatement('DROP TABLE supplier_payments');
    await d1.customStatement('ALTER TABLE suppliers DROP COLUMN opening_due');
    await d1.customStatement('PRAGMA user_version = 11');
    await d1.close();
    d1 = AppDatabase(NativeDatabase(f));
    final s2 = RiekiStore(d1);
    while (!s2.ready) {
      await settle();
    }
    expect(s2.supplierPayments.single.amount, di(1050));
    expect(s2.supplierPayments.single.note, contains('Assumed paid'));
    expect(s2.payables.outstanding(sup), zero);
    s2.dispose();
    await d1.close();
    dir.deleteSync(recursive: true);
  });
}
