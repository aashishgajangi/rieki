import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'dart:io';

import 'package:rieki/data/store.dart';
import 'package:rieki/features/billing/invoice_pdf.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late RiekiStore store;
  late int ladoo, dealer, outOfState;

  Future<void> setUpWith(GstScheme scheme) async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'Nisargalahari',
        type: BusinessType.manufacturer,
        gstScheme: scheme,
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
        hsn: const Value('1704'),
        standardCost: Value(d('10.094125')),
        salePrice: Value(di(15)),
      ),
      const [],
    );
    dealer = await db.into(db.customers).insert(
      CustomersCompanion.insert(name: 'Shree Sweets', type: CustomerType.business, stateCode: const Value('27')),
    );
    outOfState = await db.into(db.customers).insert(
      CustomersCompanion.insert(name: 'Goa Mart', type: CustomerType.business, stateCode: const Value('30')),
    );
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    await store.stock.recordCount(ladoo, di(100)); // 100 ladoos at ₹10.094125
    await settle();
  }

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  SaleDraft dealerBill({int? customer, Rational? paid}) {
    final d = SaleDraft()
      ..customerId = customer
      ..channel = SaleChannel.dealer
      ..pricesIncludeTax = false
      ..date = DateTime(2026, 11, 6);
    d.lines.add(
      SaleLineDraft()
        ..itemId = ladoo
        ..qty = di(80)
        ..unit = 'pcs'
        ..price = di(15)
        ..gstRate = di(5),
    );
    if (paid != null) d.paid[PayMode.upi] = paid;
    return d;
  }

  test('golden sale S1: 80 ladoos to a dealer, part paid, rest on credit', () async {
    await setUpWith(GstScheme.regular);
    final id = await store.salesSvc.post(dealerBill(customer: dealer, paid: di(760)));
    await settle();
    final s = store.sales.single;
    expect(s.id, id);
    expect(s.invoiceNo, 'INV/26-27/0001');
    expect(fixed(s.taxable, 2), '1200.00');
    expect([fixed(s.cgst, 2), fixed(s.sgst, 2), fixed(s.igst, 2)], ['30.00', '30.00', '0.00']);
    expect(fixed(s.total, 2), '1260.00');
    expect(fixed(s.costOfGoods, 2), '807.53');
    expect(fixed(s.taxable - s.costOfGoods, 2), '392.47'); // profit
    expect(store.inventory.onHand('$ladoo'), di(20));
    expect(store.salesSvc.outstanding(dealer), di(500));

    await store.salesSvc.receivePayment(dealer, di(500), PayMode.cash);
    await settle();
    expect(store.salesSvc.outstanding(dealer), zero);
  });

  test('other state → IGST; next number continues', () async {
    await setUpWith(GstScheme.regular);
    await store.salesSvc.post(dealerBill(customer: dealer, paid: di(1260)));
    await settle();
    await store.salesSvc.post(dealerBill(customer: outOfState, paid: di(0))..lines.single.qty = di(10));
    await settle();
    final s = store.sales.firstWhere((x) => x.customerId == outOfState);
    expect(s.invoiceNo, 'INV/26-27/0002');
    expect(s.interState, isTrue);
    expect(fixed(s.igst, 2), '7.50');
    expect(s.cgst, zero);
  });

  test('cancel: stock back, payments cancelled, number never reused', () async {
    await setUpWith(GstScheme.regular);
    final id = await store.salesSvc.post(dealerBill(customer: dealer, paid: di(760)));
    await settle();
    await store.salesSvc.cancel(id, reason: 'wrong rate');
    await settle();
    expect(store.inventory.onHand('$ladoo'), di(100));
    expect(store.salesSvc.outstanding(dealer), zero);
    expect(store.sales.single.cancelled, isTrue);
    expect(store.salesSvc.nextInvoiceNo(DateTime(2026, 11, 7)), 'INV/26-27/0002');
  });

  test('composition / unregistered: Bill of Supply, no GST charged', () async {
    await setUpWith(GstScheme.composition);
    final p = store.salesSvc.preview(dealerBill(customer: dealer));
    expect(p.billOfSupply, isTrue);
    expect(p.invoice.tax, zero);
    expect(fixed(p.total, 2), '1200.00');
  });

  test('counter MRP price incl. GST: ₹15.75 shown → taxable ₹15, GST 75 paise', () async {
    await setUpWith(GstScheme.regular);
    final item = store.item(ladoo)!;
    expect(store.salesSvc.defaultPrice(item, 'pcs', includeTax: true), d('15.75'));
    final dr = SaleDraft()..pricesIncludeTax = true;
    dr.lines.add(
      SaleLineDraft()
        ..itemId = ladoo
        ..qty = one
        ..unit = 'pcs'
        ..price = d('15.75')
        ..gstRate = di(5),
    );
    dr.paid[PayMode.cash] = di(16);
    final p = store.salesSvc.preview(dr);
    expect(fixed(p.invoice.taxable, 2), '15.00');
    expect(fixed(p.total, 2), '16.00'); // 15.75 rounded to the rupee
  });

  test('walk-in cannot take credit; short stock is refused; nothing written', () async {
    await setUpWith(GstScheme.regular);
    await expectLater(store.salesSvc.post(dealerBill(paid: di(100))), throwsArgumentError);
    await expectLater(
      store.salesSvc.post(dealerBill(customer: dealer)..lines.single.qty = di(150)),
      throwsA(isA<InsufficientStock>()),
    );
    await settle();
    expect(store.sales, isEmpty);
    expect(store.inventory.onHand('$ladoo'), di(100));
  });

  test('invoice PDF for golden sale S1 (saved to test/screens/demo_invoice.pdf)', () async {
    await setUpWith(GstScheme.regular);
    await (db.update(db.businesses)).write(const BusinessesCompanion(gstin: Value('27AAPFU0939F1ZV')));
    await (db.update(db.customers)..where((c) => c.id.equals(dealer)))
        .write(const CustomersCompanion(gstin: Value('27AAGCB7383J1Z2'), phone: Value('9800000000')));
    final id = await store.salesSvc.post(dealerBill(customer: dealer, paid: di(760)));
    await settle();
    final bytes = await buildInvoicePdf(store, id);
    expect(bytes.length, greaterThan(1000));
    Directory('test/screens').createSync(recursive: true);
    File('test/screens/demo_invoice.pdf').writeAsBytesSync(bytes);
  });
}
