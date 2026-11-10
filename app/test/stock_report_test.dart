import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/purchase/purchase_screen.dart';
import 'package:rieki/features/reports/stock_report_screen.dart';
import 'package:rieki_core/rieki_core.dart';

// Stock report (docs R23): where stock came from and where it went.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('summary shows bought, written off and the end value; register opens the bill', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    db.saveItem(ItemsCompanion.insert(name: 'Sugar', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)), const []);
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: StockReportScreen())));
    await flush();
    final p = PurchaseDraft()..date = DateTime.now();
    p.lines
      ..clear()
      ..add(PurchaseLineDraft()
        ..itemId = 1
        ..qty = d('10')
        ..unit = 'kg'
        ..rate = d('45')
        ..gstRate = di(5));
    store.stock.postPurchase(p);
    await flush();
    store.stock.writeOff(1, d('2'), note: 'rats');
    await flush();

    expect(find.text('Sugar'), findsOneWidget);
    expect(find.text('Lost ₹90.00 of stock (written off + count shortages)'), findsOneWidget);
    await tester.tap(find.text('Sugar'));
    await tester.pumpAndSettle();
    expect(find.text('Bought'), findsWidgets);
    expect(find.text('+10 kg'), findsOneWidget);
    expect(find.text('-2 kg'), findsOneWidget);
    expect(find.text('8 kg'), findsOneWidget); // at the end

    await tester.tap(find.text('Leakage'));
    await tester.pumpAndSettle();
    expect(find.text('Stock lost'), findsOneWidget);
    expect(find.text('written off 2 kg'), findsOneWidget);
    expect(find.text('All stock is moving'), findsOneWidget);

    await tester.tap(find.text('All movements'));
    await tester.pumpAndSettle();
    expect(find.text('2 movements, newest first'), findsOneWidget);
    expect(find.textContaining('rats'), findsOneWidget);
    await tester.tap(find.text('Sugar · Purchase'));
    await tester.pumpAndSettle();
    expect(find.byType(BillDetail), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
