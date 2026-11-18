import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/stock/stock_screen.dart';
import 'package:rieki_core/rieki_core.dart';

// R23a: tapping an item proves its stock — in − out = closing, every entry
// with its document and the balance after it.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('stock proof: 100 counted, bill of 7 → 93, with documents', (tester) async {
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    db.saveItem(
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
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await flush();
    store.stock.recordCount(1, di(100));
    await flush();
    store.salesSvc.post(
      SaleDraft()
        ..date = DateTime(2026, 11, 18, 11)
        ..lines.add(SaleLineDraft()
          ..itemId = 1
          ..qty = di(7)
          ..unit = 'pcs'
          ..price = di(15)
          ..gstRate = di(5))
        ..paid[PayMode.cash] = di(105),
    );
    await flush();

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: StockDetail(itemId: 1))));
    await flush();
    expect(find.text('In +100  −  Out 7  =  93 pcs'), findsOneWidget);
    expect(find.textContaining('Matches the stock shown above'), findsOneWidget);
    expect(find.textContaining('Bill INV/'), findsOneWidget);
    expect(find.textContaining('Stock count'), findsOneWidget);
    expect(find.text('stock 93'), findsOneWidget);
    expect(find.text('stock 100'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
