import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/recipes/recipe_wizard.dart';
import 'package:rieki_core/rieki_core.dart';

// "Make a recipe" guide, start to finish, typing new items as we go.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('product → new ingredient → new packing → gas & labour → price', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: RecipeWizard())));
    await flush();
    Finder field(String label) => find.widgetWithText(TextField, label);

    // 1. Product: 40 pieces of 25 g.
    await tester.enterText(field('Product name'), 'Kaju katli');
    await tester.enterText(find.byType(TextField).at(1), '40');
    await tester.enterText(find.byType(TextField).at(2), '25');
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.widgetWithText(TextField, 'Item'), findsNothing); // no silent 5%: still on step 1
    await tester.ensureVisible(find.text('5%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5%'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // 2. A new ingredient: Kaju at ₹800/kg, 0.5 kg in the batch.
    await tester.enterText(field('Item'), 'Kaju');
    await tester.pump();
    expect(find.text('New item — what do you pay?'), findsOneWidget);
    await tester.enterText(field('price'), '800');
    await tester.enterText(find.byType(TextField).last, '0.5'); // kg
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // 3. Packing: one box (₹5) per piece.
    await tester.tap(find.text('Add packing'));
    await tester.pump();
    await tester.enterText(field('Packing item'), 'Box');
    await tester.pump();
    await tester.enterText(field('price'), '5');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // 4. Gas ₹50, labour ₹200 for the batch.
    await tester.enterText(find.byType(TextField).at(0), '50');
    await tester.enterText(find.byType(TextField).at(2), '200');
    await tester.pump();
    await tester.tap(find.text('See the cost'));
    await flush(12);

    // (400 kaju + 40 boxes × 5 + 50 + 200) / 40 pieces = ₹21.25 a piece.
    expect(find.text('Kaju katli costs ₹21.25 per piece'), findsOneWidget);
    final f = store.formulas.single;
    expect(f.outputQty, di(40));
    final lines = store.linesOf(f.id);
    expect(lines.map((l) => '${store.item(l.itemId)!.name} ${qtyText(l.qty)} ${l.unit}'), ['Kaju 0.5 kg', 'Box 40 pcs']);
    expect(store.items.firstWhere((i) => i.name == 'Box').stockClass, StockClass.packing);
    expect(store.directCostsOf(f.id).map((c) => c.name), ['Gas', 'Labour']);

    // 5. Prices are typed including GST (the default setting, R26a): the
    // 40% chip is 21.25 ÷ 0.6 = 35.42 + 5% = 37.19 → ₹38 the customer pays,
    // which really is a 41% margin. Done saves it before GST (38 ÷ 1.05).
    expect(find.text('What will you sell it for? (per piece, including GST)'), findsOneWidget);
    await tester.tap(find.text('₹38.00 · 41% margin'));
    await tester.pump();
    expect(find.text('You earn ₹14.94 on every piece'), findsOneWidget);
    expect(find.text('₹36.19 + 5% GST · customer pays ₹38.00'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await flush();
    expect(store.items.firstWhere((i) => i.name == 'Kaju katli').salePrice, priceBeforeGst(di(38), di(5)));
    expect(store.items.firstWhere((i) => i.name == 'Kaju katli').gstRate, di(5));
    expect(store.items.firstWhere((i) => i.name == 'Kaju').gstRate, Rational.zero); // bought: rate comes from each bill

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });

  testWidgets('first time, count not known: pieces estimated from weight; a batch corrects it', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: RecipeWizard())));
    await flush();
    Finder field(String label) => find.widgetWithText(TextField, label);

    // 1. Ladoo, count not known yet, about 30 g a piece.
    await tester.enterText(field('Product name'), 'Besan ladoo');
    await tester.tap(find.text('Not sure yet'));
    await tester.pump();
    expect(find.textContaining('No problem'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '30');
    await tester.ensureVisible(find.text('5%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5%'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // 2. Besan 1 kg + sugar 0.8 kg → 1.8 kg ÷ 30 g = about 60 pieces.
    await tester.enterText(field('Item'), 'Besan');
    await tester.pump();
    await tester.enterText(field('price'), '120');
    await tester.enterText(find.byType(TextField).last, '1');
    await tester.pump();
    await tester.tap(find.text('Add another'));
    await tester.pump();
    await tester.enterText(field('Item').last, 'Sugar');
    await tester.pump();
    await tester.enterText(field('price').last, '45');
    await tester.enterText(find.byType(TextField).last, '0.8');
    await tester.pump();
    expect(find.textContaining('About 60 pieces of 30 g from 1.8 kg'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // 3. A box per piece; 4. gas ₹30.
    await tester.tap(find.text('Add packing'));
    await tester.pump();
    await tester.enterText(field('Packing item'), 'Box');
    await tester.pump();
    await tester.enterText(field('price'), '2');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.pump();
    await tester.tap(find.text('See the cost'));
    await flush(12);

    final f = store.formulas.single;
    expect(f.outputQty, di(60));
    Rational boxes() => store.linesOf(f.id).firstWhere((l) => store.item(l.itemId)!.name == 'Box').qty;
    expect(boxes(), di(60));

    // The first batch really made 56: the recipe takes the real count.
    db.setPiecesPerBatch(f.id, di(56));
    await flush();
    expect(store.formulas.single.outputQty, di(56));
    expect(boxes(), di(56)); // one box per piece still
    expect(store.linesOf(f.id).firstWhere((l) => store.item(l.itemId)!.name == 'Besan').qty, di(1)); // ingredients unchanged

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
