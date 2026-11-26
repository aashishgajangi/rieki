import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/items/items_screen.dart';
import 'package:rieki_core/rieki_core.dart';

// Items list (release 1.2): every row says what it costs and what it sells
// for — "Buy ₹6.00 · Sell ₹10.00" — and what kind of item it is.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('a shop sees buy and sell prices; missing price says Set price', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'),
    );
    ItemsCompanion it(String name, {Rational? cost, Rational? price, Rational? gst, bool stock = true}) => ItemsCompanion.insert(
      name: name,
      kind: ItemKind.purchased,
      stockUnit: 'pcs',
      tracking: Tracking.none,
      gstRate: gst ?? zero,
      standardCost: Value(cost),
      salePrice: Value(price),
      trackStock: Value(stock),
    );
    db.saveItem(it('Pen', cost: di(6), price: di(10)), []);
    db.saveItem(it('Notebook', cost: d('42.5')), []);
    // Stored before GST; Settings types prices including GST (R26a): ₹118.
    db.saveItem(it('Charger', cost: di(70), price: di(100), gst: di(18)), []);
    db.saveItem(it('Lamination', price: di(20), stock: false), []);
    // Also sold as a box of 10 at its own price (docs R1b).
    db.saveItem(it('Marker', cost: di(25), price: di(40)), [
      ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'box', toQty: di(10), toUnit: 'pcs'),
    ], prices: [ItemUnitPricesCompanion.insert(itemId: 0, unit: 'box', price: di(350))]);
    final store = RiekiStore(db);
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 50));
    }

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: Scaffold(body: ItemsScreen()))));
    await tester.pump();

    Finder row(String name) => find.ancestor(of: find.text(name), matching: find.byType(ListTile));
    void shows(String name, List<String> texts) {
      for (final s in texts) {
        expect(find.descendant(of: row(name), matching: find.text(s)), findsOneWidget, reason: '$name: $s');
      }
    }

    shows('Pen', ['Goods I buy and sell', 'Buy ₹6.00', 'Sell ₹10.00', ' per piece']);
    shows('Notebook', ['Buy ₹42.50', 'Set price']);
    shows('Charger', ['Buy ₹70.00', 'Sell ₹118.00']);
    shows('Lamination', ['Service / no stock', 'Sell ₹20.00']);
    shows('Marker', ['Sell ₹40.00', ' · ₹350.00 per box']);
    expect(find.descendant(of: row('Lamination'), matching: find.text('no cost')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
