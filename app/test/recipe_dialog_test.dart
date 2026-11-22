import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/recipes/cost_cards.dart';
import 'package:rieki/features/recipes/recipe_costing_screen.dart' show NewFormulaDialog;
import 'package:rieki_core/rieki_core.dart';

// New recipe: plain questions (what, counted how, how many per batch), and
// the recipe's price suggestion can become the selling price billing uses.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> flush(WidgetTester tester, [int n = 6]) async {
    for (var i = 0; i < n; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<RiekiStore> openDialog(WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    final store = RiekiStore(db);
    await tester.pumpWidget(
      AppScope(
        store: store,
        child: MaterialApp(
          home: Builder(
            builder: (c) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog(context: c, builder: (_) => NewFormulaDialog(store: store)),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await flush(tester);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> done(WidgetTester tester, RiekiStore store) async {
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  }

  testWidgets('pieces: name, how many per batch, then ingredients', (tester) async {
    final store = await openDialog(tester);
    await tester.tap(find.text('Next: add ingredients'));
    await tester.pump();
    expect(find.text('Type the product name'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Product name'), 'Bread loaf 400 g');
    expect(find.text('How many pcs does one batch make?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '40');
    await tester.enterText(find.byType(TextField).at(2), '35');
    await tester.tap(find.text('Next: add ingredients'));
    await tester.pump();
    expect(find.text('Choose the GST you charge customers below'), findsOneWidget); // no silent 5%
    await tester.ensureVisible(find.text('5%'));
    await tester.tap(find.text('5%'));
    await tester.pump();
    await tester.tap(find.text('Next: add ingredients'));
    await flush(tester, 10);
    final bread = store.items.singleWhere((i) => i.name == 'Bread loaf 400 g');
    expect(bread.kind, ItemKind.manufactured);
    expect(bread.stockUnit, 'pcs');
    // Optional price given at creation, typed including GST (docs R26a).
    expect(bread.salePrice, d('33.333333'));
    expect(store.salesSvc.defaultPrice(bread, 'pcs', includeTax: true), di(35));
    expect(bread.gstRate, di(5));
    final f = store.formulaForItem(bread.id)!;
    expect(f.outputQty, di(40));
    expect(f.outputMode, isNot(OutputMode.fromIngredients));
    await done(tester, store);
  });

  testWidgets('by weight: no batch count asked, worked out from ingredients', (tester) async {
    final store = await openDialog(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Product name'), 'Kaju katli');
    await tester.tap(find.text('By weight (kg)'));
    await tester.pump();
    expect(find.textContaining('How many'), findsNothing);
    expect(find.textContaining('from the weight of the ingredients'), findsOneWidget);
    await tester.ensureVisible(find.text('0%'));
    await tester.tap(find.text('0%'));
    await tester.pump();
    await tester.tap(find.text('Next: add ingredients'));
    await flush(tester, 10);
    final katli = store.items.singleWhere((i) => i.name == 'Kaju katli');
    expect(katli.stockUnit, 'kg');
    expect(store.formulaForItem(katli.id)!.outputMode, OutputMode.fromIngredients);
    await done(tester, store);
  });

  testWidgets('price suggestion can be saved as the selling price', (tester) async {
    Rational? saved;
    Widget card(Rational? current) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PricingCard(
            unitCost: di(20),
            overhead: zero,
            unitLabel: 'pcs',
            mode: PriceMode.margin,
            target: di(50),
            roundStep: null,
            gstRate: di(5),
            onMode: (_) {},
            onTarget: (_) {},
            onRound: (_) {},
            onGst: (_) {},
            currentPrice: current,
            onUsePrice: (p) => saved = p,
          ),
        ),
      ),
    );
    await tester.pumpWidget(card(null));
    expect(find.textContaining('No selling price saved yet'), findsOneWidget);
    await tester.tap(find.text('Use ₹40.00'));
    expect(saved, di(40)); // cost 20 at 50% margin
    await tester.pumpWidget(card(di(40)));
    expect(find.text('This is your selling price in billing.'), findsOneWidget);
    await tester.pumpWidget(card(di(35)));
    expect(find.text('Change to ₹40.00'), findsOneWidget);
  });

  testWidgets('profit per piece, per kg and per batch', (tester) async {
    Rational? saved;
    Widget card(Rational? price) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ProfitCard(
            productName: 'Besan Ladoo',
            stockUnit: 'pcs',
            salePrice: price,
            fullCostPerStockUnit: d('21.5'),
            batchStockQty: di(43),
            batchLabel: 'One batch (43 pcs)',
            units: [('pcs', one), ('kg', di(20))],
            onPrice: (v) => saved = v,
          ),
        ),
      ),
    );
    await tester.pumpWidget(card(null));
    expect(find.textContaining('Pick a margin above or type your price'), findsOneWidget);
    expect(find.text('₹31.00 · 31% margin'), findsOneWidget); // 21.5 ÷ 0.7 = 30.71, rounded up; real margin 30.6%
    await tester.enterText(find.byType(TextField), '35');
    expect(saved, di(35));
    await tester.pumpWidget(card(di(35)));
    expect(find.text('₹13.50'), findsOneWidget); // per piece
    expect(find.text('₹270.00'), findsOneWidget); // per kg
    expect(find.text('₹580.50'), findsOneWidget); // per batch
    expect(find.text('You earn ₹13.50 on every piece'), findsOneWidget);
    expect(find.textContaining('38.6% of the price'), findsOneWidget);
    // One tap on a margin sets the billing price.
    await tester.tap(find.text('₹36.00 · 40% margin'));
    expect(saved, di(36));
  });
}
