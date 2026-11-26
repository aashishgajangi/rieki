import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/items/item_editor.dart';
import 'package:rieki_core/rieki_core.dart';

// docs R26: changing an item's unit converts its stock (the owner changed
// Besan Ladoo from kg to pcs and the stock stayed "99" at the kg cost).
// docs R26a: selling prices typed including GST.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<(RiekiStore, Future<void> Function([int]))> setUp(WidgetTester tester, {bool incl = true}) async {
    tester.view.physicalSize = const Size(600, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'N',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
        pricesInclGst: Value(incl),
      ),
    );
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await flush();
    return (store, flush);
  }

  Future<void> open(WidgetTester tester, RiekiStore store, ItemRow? item) async {
    await tester.pumpWidget(AppScope(
      store: store,
      child: MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => ItemEditor(item: item))),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> pickUnit(WidgetTester tester, String from, String to) async {
    final dd = find.widgetWithText(DropdownButtonFormField<String>, from);
    await tester.ensureVisible(dd);
    await tester.tap(dd);
    await tester.pumpAndSettle();
    await tester.tap(find.text(to).last);
    await tester.pumpAndSettle();
  }

  Future<void> tearDown(WidgetTester tester, RiekiStore store) async {
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  }

  testWidgets('kg → pcs with 1 pcs = 50 g: 100 kg becomes 2000 pcs at the same value', (tester) async {
    final (store, flush) = await setUp(tester);
    store.db.saveItem(
      ItemsCompanion.insert(
        name: 'Besan Ladoo',
        kind: ItemKind.purchased,
        stockUnit: 'kg',
        tracking: Tracking.none,
        gstRate: di(5),
        standardCost: Value(di(345)),
        salePrice: Value(di(432)),
      ),
      [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'pcs', toQty: di(50), toUnit: 'g')],
    );
    await flush();
    final id = store.items.single.id;
    store.stock.recordCount(id, di(100));
    await flush();
    final value = store.inventory.onHandValue('$id');
    expect(value, di(34500));

    await open(tester, store, store.item(id));
    // Typed including GST: 432 before GST shows as 453.60.
    expect(find.textContaining('(inclusive of GST'), findsOneWidget);
    await pickUnit(tester, 'kg', 'pcs');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Change unit from kg to pcs?'), findsOneWidget);
    expect(find.textContaining('100 kg → 2000 pcs'), findsOneWidget);
    expect(find.textContaining('₹453.60/kg → ₹22.68/pcs'), findsOneWidget);
    await tester.tap(find.text('Change unit'));
    await flush();

    final item = store.item(id)!;
    expect(item.stockUnit, 'pcs');
    expect(store.inventory.onHand('$id'), di(2000));
    expect(store.inventory.onHandValue('$id'), value);
    expect(item.standardCost, d('17.25'));
    expect(item.salePrice, d('21.6'));
    expect(store.salesSvc.defaultPrice(item, 'pcs', includeTax: true), d('22.68'));
    // Nothing was edited or deleted in the ledger: count + unit change out + in.
    expect(store.movements.map((m) => m.type), [MovementType.adjustmentIn, MovementType.unitChangeOut, MovementType.unitChangeIn]);
    await tearDown(tester, store);
  });

  testWidgets('stock but no way to convert: refused with what to do', (tester) async {
    final (store, flush) = await setUp(tester);
    store.db.saveItem(
      ItemsCompanion.insert(name: 'Ghee', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5), standardCost: Value(di(600))),
      const [],
    );
    await flush();
    final id = store.items.single.id;
    store.stock.recordCount(id, di(4));
    await flush();
    await open(tester, store, store.item(id));
    await pickUnit(tester, 'kg', 'pcs');
    await tester.tap(find.text('Save'));
    await flush();
    expect(find.textContaining('You have 4 kg. Add a conversion'), findsOneWidget);
    expect(store.item(id)!.stockUnit, 'kg');
    expect(store.inventory.onHand('$id'), di(4));
    await tearDown(tester, store);
  });

  testWidgets('₹35 typed including GST: bill shows ₹35, profit uses ₹33.33', (tester) async {
    final (store, flush) = await setUp(tester);
    await open(tester, store, null);
    await tester.enterText(find.widgetWithText(TextField, 'Item name'), 'Kaju Katli');
    // "What is this item?" → Product I make (docs/04 §4).
    await tester.tap(find.text('Raw material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Product I make').last);
    await tester.pumpAndSettle();
    final price = find.ancestor(of: find.text('₹'), matching: find.byType(TextField)).last;
    await tester.ensureVisible(find.text('5%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5%'));
    await tester.pump();
    await tester.enterText(price, '35');
    await tester.pump();
    expect(find.text('₹33.33'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await flush();
    final item = store.items.singleWhere((i) => i.name == 'Kaju Katli');
    expect(item.salePrice, d('33.333333'));
    expect(store.salesSvc.defaultPrice(item, item.stockUnit, includeTax: true), d('35'));
    await tearDown(tester, store);
  });

  testWidgets('setting off: ₹35 is before GST', (tester) async {
    final (store, flush) = await setUp(tester, incl: false);
    await open(tester, store, null);
    await tester.enterText(find.widgetWithText(TextField, 'Item name'), 'Kaju Katli');
    // "What is this item?" → Product I make (docs/04 §4).
    await tester.tap(find.text('Raw material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Product I make').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('(exclusive of GST'), findsOneWidget);
    final price = find.ancestor(of: find.text('₹'), matching: find.byType(TextField)).last;
    await tester.ensureVisible(find.text('5%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5%'));
    await tester.pump();
    await tester.enterText(price, '35');
    await tester.tap(find.text('Save'));
    await flush();
    expect(store.items.singleWhere((i) => i.name == 'Kaju Katli').salePrice, di(35));
    await tearDown(tester, store);
  });
}
