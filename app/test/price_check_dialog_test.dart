import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/purchase/price_check_dialog.dart';
import 'package:rieki_core/rieki_core.dart';

// docs R8a: after a purchase, "Costs went up — check your prices". Only the
// ticked prices change.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('tick, untick, update only the ticked prices', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(BusinessesCompanion.insert(name: 'S', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'));
    for (final (n, price) in [('Kaju', 475), ('Badam', 900)]) {
      db.saveItem(
        ItemsCompanion.insert(name: n, kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5),
            salePrice: Value(priceBeforeGst(di(price), di(5)))),
        const [],
      );
    }
    final store = RiekiStore(db);
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    final kaju = store.items.firstWhere((i) => i.name == 'Kaju');
    final badam = store.items.firstWhere((i) => i.name == 'Badam');
    final list = [
      (kaju, suggestPriceForCost(price: kaju.salePrice!, oldCost: di(400), newCost: di(420), gstRate: di(5), inclGst: true)!),
      (badam, suggestPriceForCost(price: badam.salePrice!, oldCost: di(700), newCost: di(760), gstRate: di(5), inclGst: true)!),
    ];
    await tester.pumpWidget(AppScope(
      store: store,
      child: MaterialApp(
        home: Builder(builder: (c) => TextButton(onPressed: () => showPriceCheck(c, store, list), child: const Text('go'))),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Costs went up — check your prices'), findsOneWidget);
    expect(find.textContaining('Cost ₹400.00 → ₹420.00 per kg'), findsOneWidget);
    expect(find.text('₹499.00'), findsOneWidget); // kaju suggestion, incl. GST
    expect(find.text('Update 2 prices'), findsOneWidget);
    await tester.tap(find.text('Badam'));
    await tester.pumpAndSettle();
    expect(find.text('Update 1 price'), findsOneWidget);
    await tester.tap(find.text('Update 1 price'));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(priceWithGst(store.item(kaju.id)!.salePrice!, di(5)), di(499));
    expect(priceWithGst(store.item(badam.id)!.salePrice!, di(5)), di(900)); // unticked: unchanged

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
