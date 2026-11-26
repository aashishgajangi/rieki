import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/items/item_editor.dart';
import 'package:rieki_core/rieki_core.dart';

// docs R1b in the item form: kaju kept in kg also sells as a 250 g box at
// its own price ₹130 (typed including GST).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('add a selling unit: the box, what it holds, its own price', (tester) async {
    tester.view.physicalSize = const Size(700, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'retail'),
    );
    db.saveItem(
      ItemsCompanion.insert(
        name: 'Kaju',
        kind: ItemKind.purchased,
        stockUnit: 'kg',
        tracking: Tracking.none,
        gstRate: di(5),
        standardCost: Value(di(400)),
        salePrice: Value(priceBeforeGst(di(475), di(5))),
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
    final kaju = store.items.single;
    await tester.pumpWidget(AppScope(
      store: store,
      child: MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => ItemEditor(item: kaju))),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await flush();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Also sold by'), findsOneWidget);
    await tester.tap(find.textContaining('Add a selling unit'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    await tester.enterText(find.descendant(of: dialog, matching: find.byType(TextField)).first, 'box');
    await tester.pumpAndSettle();
    // A box is not a standard unit: it asks what 1 box holds.
    expect(find.text('How much is in 1 box?'), findsOneWidget);
    final fields = find.descendant(of: dialog, matching: find.byType(TextField));
    await tester.enterText(fields.at(1), '250');
    await tester.tap(find.descendant(of: dialog, matching: find.byType(DropdownButton<String>)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('g').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: dialog, matching: find.byType(TextField)).at(2), '130');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('1 box = 0.25 kg'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await flush();
    expect(store.unitPricesOf(kaju.id), {'box': priceBeforeGst(di(130), di(5))});
    expect(store.converter(kaju.id).toStock(di(2), Units.parse('box')), d('0.5'));
    expect(store.salesSvc.defaultPrice(store.item(kaju.id)!, 'box', includeTax: true), di(130));

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
