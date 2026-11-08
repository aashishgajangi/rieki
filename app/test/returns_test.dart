import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/reports_service.dart';
import 'package:rieki/data/returns_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late RiekiStore store;
  late int ladoo, dealer;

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
        standardCost: Value(d('10.094125')),
        salePrice: Value(di(15)),
      ),
      const [],
    );
    dealer = await db
        .into(db.customers)
        .insert(
          CustomersCompanion.insert(name: 'Shree Sweets', type: CustomerType.business, stateCode: const Value('27')),
        );
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    await store.stock.recordCount(ladoo, di(100));
    await settle();
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  Future<SaleRow> sell(int qty, {int? customer, bool payAll = true}) async {
    final dr = SaleDraft()
      ..customerId = customer
      ..pricesIncludeTax = false
      ..date = DateTime.now();
    dr.lines.add(
      SaleLineDraft()
        ..itemId = ladoo
        ..qty = di(qty)
        ..unit = 'pcs'
        ..price = di(15)
        ..gstRate = di(5),
    );
    if (payAll) dr.paid[PayMode.cash] = store.salesSvc.preview(dr).total;
    final id = await store.salesSvc.post(dr);
    await settle();
    return store.sales.firstWhere((s) => s.id == id);
  }

  ReturnDraft ret(SaleRow s, Rational qty, {bool restock = true, PayMode? refund = PayMode.cash}) {
    final l = store.saleLines.firstWhere((x) => x.saleId == s.id);
    return ReturnDraft(s.id)
      ..refundMode = refund
      ..lines[l.id] = (ReturnLineDraft(l.id)
        ..qty = qty
        ..restock = restock);
  }

  test('return 3 of 3 in three steps: amounts add up exactly; stock and cost come back', () async {
    final s = await sell(3); // taxable 45, CGST 1.13 + SGST 1.13 (each rounded, R9), total 47.26 → 47
    expect(fixed(s.total, 2), '47.00');
    for (var i = 0; i < 3; i++) {
      await store.returns.post(ret(s, one));
      await settle();
    }
    final notes = store.creditNotes;
    expect(notes.map((c) => c.noteNo).toSet().length, 3);
    expect(sumOf(notes.map((c) => c.taxable)), di(45));
    expect(sumOf(notes.map((c) => c.cgst + c.sgst)), d('2.26')); // exactly the bill's tax
    expect(sumOf(notes.map((c) => c.total)), s.total); // whole bill returned → exactly the bill total
    expect(store.inventory.onHand('$ladoo'), di(100));
    expect(fixed(store.inventory.onHandValue('$ladoo'), 4), fixed(di(100) * d('10.094125'), 4));
    // cannot return more
    expect(() => store.returns.preview(ret(s, one)), throwsArgumentError);
  });

  test('damaged return: not restocked, cost stays as cost of goods', () async {
    final s = await sell(10);
    await store.returns.post(ret(s, di(2), restock: false));
    await settle();
    expect(store.inventory.onHand('$ladoo'), di(90));
    final month = Period.presets(DateTime.now())[2];
    final pnl = store.reports.pnl(month);
    expect(fixed(pnl.sales, 2), '120.00'); // 150 − 30
    expect(fixed(pnl.costOfGoods, 2), fixed(di(10) * d('10.094125'), 2)); // all 10 still cost
  });

  test('credit customer: return reduces dues; refund in cash does not', () async {
    final s = await sell(10, customer: dealer, payAll: false); // owes 158 (157.50 → 158)
    expect(store.salesSvc.outstanding(dealer), s.total);
    await store.returns.post(ret(s, di(2), refund: null)); // credit to account
    await settle();
    final cn = store.creditNotes.single;
    expect(store.salesSvc.outstanding(dealer), s.total - cn.total);
    await store.returns.post(ret(s, di(1))); // cash refund: dues unchanged
    await settle();
    expect(store.salesSvc.outstanding(dealer), s.total - cn.total);
  });

  test('walk-in must be refunded in money; bill with returns cannot be cancelled', () async {
    final s = await sell(5);
    expect(() => store.returns.preview(ret(s, one, refund: null)), throwsArgumentError);
    await store.returns.post(ret(s, one));
    await settle();
    await expectLater(store.salesSvc.cancel(s.id), throwsArgumentError);
    expect(store.sales.single.cancelled, isFalse);
  });

  test('reports net of returns: GST collected and product quantity', () async {
    final s = await sell(10);
    await store.returns.post(ret(s, di(4)));
    await settle();
    final month = Period.presets(DateTime.now())[2];
    final (out, _) = store.reports.gst(month);
    expect(fixed(out, 2), '4.50'); // 7.50 − 3.00
    expect(store.reports.byProduct(month).single.qty, di(6));
  });
}
