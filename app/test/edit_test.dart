import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/purchase_returns_service.dart';
import 'package:rieki/data/returns_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;
  late int ladoo, maida, dealer, mill, other;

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
    ladoo = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Besan Ladoo',
        kind: ItemKind.manufactured,
        stockUnit: 'pcs',
        tracking: Tracking.batch,
        gstRate: di(5),
        standardCost: Value(di(10)),
        salePrice: Value(di(15)),
      ),
      const [],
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
    dealer = await db
        .into(db.customers)
        .insert(
          CustomersCompanion.insert(name: 'Shree Sweets', type: CustomerType.business, stateCode: const Value('27')),
        );
    mill = await db.saveSupplier(SuppliersCompanion.insert(name: 'Mill', stateCode: const Value('27')));
    other = await db.saveSupplier(SuppliersCompanion.insert(name: 'Other Mill', stateCode: const Value('27')));
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    await store.stock.recordCount(ladoo, di(100)); // 100 pcs at ₹10
    await settle();
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  Rational onHand(int item) => store.inventory.onHand('$item');
  Rational value(int item) => store.inventory.onHandValue('$item');

  Future<SaleRow> sell(int qty, {int? customer, int price = 15, Map<PayMode, Rational>? paid}) async {
    final d = SaleDraft()
      ..customerId = customer
      ..pricesIncludeTax = false;
    d.lines.add(
      SaleLineDraft()
        ..itemId = ladoo
        ..qty = di(qty)
        ..unit = 'pcs'
        ..price = di(price)
        ..gstRate = di(5),
    );
    if (paid != null) {
      d.paid.addAll(paid);
    } else {
      d.paid[PayMode.cash] = store.salesSvc.preview(d).total;
    }
    final id = await store.salesSvc.post(d);
    await settle();
    return store.sales.firstWhere((s) => s.id == id);
  }

  SaleRow sale(int id) => store.sales.firstWhere((s) => s.id == id);

  group('R19 edit a sale', () {
    test('same number; stock, lines, payments and history follow the edit', () async {
      final s = await sell(10, paid: {PayMode.upi: di(158)}); // 150 + 3.75 + 3.75 = 157.50 → 158 (R9 round-off)
      expect(s.total, di(158));
      expect(onHand(ladoo), di(90));
      final d1 = store.salesSvc.draftFrom(s.id);
      expect(d1.lines.single.qty, di(10));
      expect(d1.paid, {PayMode.upi: di(158)});
      d1.lines.single.qty = di(12); // 180 + 4.50 + 4.50 = 189
      d1.paid
        ..clear()
        ..[PayMode.upi] = di(189);
      await store.salesSvc.edit(s.id, d1, reason: 'counted wrong');
      await settle();
      final e = sale(s.id);
      expect(e.invoiceNo, s.invoiceNo);
      expect(store.sales.length, 1);
      expect(e.total, di(189));
      expect(e.costOfGoods, di(120));
      expect(store.saleLines.where((l) => l.saleId == s.id).single.qty, di(12));
      expect(onHand(ladoo), di(88));
      expect(value(ladoo), di(880));
      final pays = store.payments.where((p) => p.saleId == s.id).toList();
      expect(pays.where((p) => !p.cancelled).single.amount, di(189));
      expect(pays.where((p) => p.cancelled).single.amount, di(158)); // kept, not deleted
      final rev = store.revisionsOf('sale', s.id).single;
      expect((rev.oldTotal, rev.newTotal, rev.reason), (di(158), di(189), 'counted wrong'));
      final snap = jsonDecode(rev.snapshot) as Map;
      expect((snap['lines'] as List).single['qty'], '10');

      // A fresh app on the same data replays to the same stock.
      final fresh = RiekiStore(db);
      while (!fresh.ready) {
        await settle();
      }
      expect(fresh.inventory.onHand('$ladoo'), di(88));
      expect(fresh.inventory.onHandValue('$ladoo'), di(880));
      fresh.dispose();
    });

    test('edit twice, then cancel: stock comes back exactly once', () async {
      final s = await sell(10);
      for (final q in [20, 5]) {
        final dr = store.salesSvc.draftFrom(s.id);
        dr.lines.single.qty = di(q);
        dr.paid
          ..clear()
          ..[PayMode.cash] = store.salesSvc.preview(dr).total;
        await store.salesSvc.edit(s.id, dr);
        await settle();
      }
      expect(onHand(ladoo), di(95));
      expect(store.revisionsOf('sale', s.id).length, 2);
      await store.salesSvc.cancel(s.id);
      await settle();
      expect(onHand(ladoo), di(100));
      expect(value(ladoo), di(1000));
    });

    test('return after an edit restocks from the edited bill only', () async {
      final s = await sell(10);
      final dr = store.salesSvc.draftFrom(s.id);
      dr.lines.single.qty = di(4);
      dr.paid
        ..clear()
        ..[PayMode.cash] = store.salesSvc.preview(dr).total;
      await store.salesSvc.edit(s.id, dr);
      await settle();
      final l = store.saleLines.firstWhere((x) => x.saleId == s.id);
      await store.returns.post(ReturnDraft(s.id)..lines[l.id] = (ReturnLineDraft(l.id)..qty = di(4)));
      await settle();
      expect(onHand(ladoo), di(100));
      expect(value(ladoo), di(1000));
    });

    test('walk-in to customer on credit: dues follow the bill', () async {
      final s = await sell(10);
      final dr = store.salesSvc.draftFrom(s.id)..customerId = dealer;
      dr.paid
        ..clear()
        ..[PayMode.cash] = di(58); // 100 left on credit
      await store.salesSvc.edit(s.id, dr);
      await settle();
      expect(sale(s.id).customerName, 'Shree Sweets');
      expect(store.salesSvc.outstanding(dealer), di(100));
      expect(store.payments.where((p) => !p.cancelled).single.customerId, dealer);
    });

    test('refused edits change nothing', () async {
      final s = await sell(10);
      Future<void> refused(SaleDraft dr, String text) async {
        final movesBefore = store.movements.length;
        await expectLater(
          store.salesSvc.edit(s.id, dr),
          throwsA(predicate((e) => '$e'.contains(text) || e is InsufficientStock)),
        );
        await settle();
        expect(store.movements.length, movesBefore);
        expect(store.revisions, isEmpty);
        expect(sale(s.id).total, di(158));
      }

      final tooMany = store.salesSvc.draftFrom(s.id);
      tooMany.lines.single.qty = di(111); // 100 + 10 back would be needed
      await refused(tooMany, 'stock');
      final otherYear = store.salesSvc.draftFrom(s.id)..date = DateTime(s.date.year - 2, 6);
      await refused(otherYear, 'financial year');
      final walkInCredit = store.salesSvc.draftFrom(s.id);
      walkInCredit.paid
        ..clear()
        ..[PayMode.cash] = di(10);
      await refused(walkInCredit, 'choose a customer');
      final overPaid = store.salesSvc.draftFrom(s.id);
      overPaid.paid[PayMode.cash] = di(500);
      await refused(overPaid, 'more than the bill');

      final l = store.saleLines.firstWhere((x) => x.saleId == s.id);
      await store.returns.post(ReturnDraft(s.id)..lines[l.id] = (ReturnLineDraft(l.id)..qty = one));
      await settle();
      await expectLater(store.salesSvc.edit(s.id, store.salesSvc.draftFrom(s.id)), throwsA(isA<ArgumentError>()));

      final c = await sell(1);
      await store.salesSvc.cancel(c.id);
      await settle();
      await expectLater(
        store.salesSvc.edit(c.id, store.salesSvc.draftFrom(c.id)),
        throwsA(predicate((e) => '$e'.contains('cancelled'))),
      );
    });
  });

  group('R19 edit a purchase', () {
    Future<int> buy({int qty = 100, String rate = '30', int? supplier, int freight = 0}) async {
      final p = PurchaseDraft()
        ..supplierId = supplier ?? mill
        ..billNo = 'B-1';
      p.lines
        ..clear()
        ..add(
          PurchaseLineDraft()
            ..itemId = maida
            ..qty = di(qty)
            ..unit = 'kg'
            ..rate = d(rate)
            ..gstRate = di(5)
            ..batchNo = 'L7',
        );
      if (freight > 0) p.charges.add(('Freight', di(freight)));
      final id = await store.stock.postPurchase(p);
      await settle();
      return id;
    }

    PurchaseBillRow bill(int id) => store.purchaseBills.firstWhere((b) => b.id == id);

    test('qty and rate corrected: stock value, payable, payments and history', () async {
      final id = await buy(freight: 100); // 3,000 + 150 + 100 = 3,250, paid in cash
      expect(value(maida), di(3100));
      final dr = await store.stock.draftFrom(id);
      expect(dr.charges, [('Freight', di(100))]);
      expect(dr.lines.single.batchNo, 'L7');
      expect(dr.paid, {PayMode.cash: di(3250)});
      dr.lines.single
        ..qty = di(90)
        ..rate = di(32); // 2,880 + 144 + 100 = 3,124
      dr.paid = {PayMode.cash: di(1000)}; // rest on credit
      await store.stock.editPurchase(id, dr, reason: 'wrong rate');
      await settle();
      expect(store.purchaseBills.length, 1);
      expect(bill(id).payable, di(3124));
      expect(onHand(maida), di(90));
      expect(value(maida), di(2980)); // 2,880 + freight 100
      expect(store.lot(store.purchaseLines.single.lotId)!.batchNo, 'L7');
      expect(store.payables.outstanding(mill), di(2124));
      expect(store.supplierPayments.where((p) => p.cancelled).single.amount, di(3250));
      final rev = store.revisionsOf('purchase', id).single;
      expect((rev.oldTotal, rev.newTotal), (di(3250), di(3124)));
      expect((jsonDecode(rev.snapshot) as Map)['otherCharges'], [
        {'name': 'Freight', 'amount': '100.00'},
      ]);
    });

    test('supplier changed: the dues move with the bill; then the bill can still be reversed', () async {
      final id = await buy();
      final dr = await store.stock.draftFrom(id)
        ..supplierId = other
        ..paid = {};
      await store.stock.editPurchase(id, dr);
      await settle();
      expect(store.payables.outstanding(mill), zero);
      expect(store.payables.outstanding(other), di(3150));
      await store.stock.reversePurchase(id);
      await settle();
      expect(onHand(maida), zero);
      expect(store.payables.outstanding(other), zero);
    });

    test('refused when stock was used, returned, or reversed — nothing written', () async {
      final id = await buy();
      await store.stock.writeOff(maida, di(5), note: 'spilt');
      await settle();
      final before = store.movements.length;
      await expectLater(
        store.stock.editPurchase(id, await store.stock.draftFrom(id)),
        throwsA(predicate((e) => '$e'.contains('already used'))),
      );
      await settle();
      expect(store.movements.length, before);
      expect(store.revisions, isEmpty);

      final id2 = await buy(qty: 10);
      final l2 = store.purchaseLines.firstWhere((l) => l.billId == id2);
      await store.purchaseReturns.post(
        PurchaseReturnDraft(id2)..lines[l2.id] = (PurchaseReturnLineDraft(l2.id)..qty = one),
      );
      await settle();
      await expectLater(
        store.stock.editPurchase(id2, await store.stock.draftFrom(id2)),
        throwsA(predicate((e) => '$e'.contains('returned to the supplier'))),
      );

      final id3 = await buy(qty: 10);
      await store.stock.reversePurchase(id3);
      await settle();
      await expectLater(
        store.stock.editPurchase(id3, await store.stock.draftFrom(id3)),
        throwsA(predicate((e) => '$e'.contains('reversed'))),
      );
    });
  });

  test('v13 → v14 adds the edit history table', () async {
    expect(db.schemaVersion, greaterThanOrEqualTo(14));
    expect(store.revisions, isEmpty);
  });
}
