import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/reports_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('report from real data: sale, write-off, expenses, investment, cancelled bill ignored', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'N',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
    final ladoo = await db.saveItem(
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
    final store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    await store.stock.recordCount(ladoo, di(200));
    final now = DateTime.now();
    SaleDraft bill(int qty) {
      final dr = SaleDraft()
        ..pricesIncludeTax = false
        ..date = now;
      dr.lines.add(
        SaleLineDraft()
          ..itemId = ladoo
          ..qty = di(qty)
          ..unit = 'pcs'
          ..price = di(15)
          ..gstRate = di(5),
      );
      dr.paid[PayMode.cash] = store.salesSvc.preview(dr).total; // rounded bill total
      return dr;
    }

    await settle();
    await store.salesSvc.post(bill(80)); // sales 1200, cost 807.53
    final cancelled = await store.salesSvc.post(bill(10));
    await store.salesSvc.cancel(cancelled);
    await store.stock.writeOff(ladoo, di(2), note: 'broken'); // 20.19
    for (final (cat, amt, kind) in [
      ('Rent', '8000', ExpenseKind.expense),
      ('Electricity', '1500', ExpenseKind.expense),
      ('Machines & equipment', '250000', ExpenseKind.investment),
    ]) {
      await db
          .into(db.expenses)
          .insert(ExpensesCompanion.insert(date: now, kind: kind, category: cat, amount: d(amt), mode: PayMode.cash));
    }
    await settle();

    final month = Period.presets(now)[2];
    final pnl = store.reports.pnl(month);
    expect(fixed(pnl.sales, 2), '1200.00');
    expect(fixed(pnl.costOfGoods, 2), '807.53');
    expect(fixed(pnl.grossProfit, 2), '392.47');
    expect(fixed(pnl.stockLosses, 2), '20.19'); // 2 × 10.094125 = 20.18825
    expect(fixed(pnl.totalExpenses, 2), '9500.00');
    expect(fixed(pnl.netProfit, 2), '-9127.72');
    expect(store.reports.capitalUpTo(month.end), di(250000));
    final (out, _) = store.reports.gst(month);
    expect(fixed(out, 2), '60.00');
    expect(store.reports.byProduct(month).single.qty, di(80));
    store.dispose();
    await db.close();
  });
}
