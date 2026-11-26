import 'package:drift/drift.dart' show driftRuntimeOptions, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/main.dart';
import 'package:rieki_core/rieki_core.dart';

AppDatabase memoryDb() => AppDatabase(NativeDatabase.memory());

Future<RiekiStore> readyStore(AppDatabase db) async {
  final store = RiekiStore(db);
  while (!store.ready) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return store;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('database', () {
    test('decimals survive a round-trip exactly (stored as text, not float)', () async {
      final db = memoryDb();
      final id = await db.saveItem(
        ItemsCompanion.insert(
          name: 'Maida',
          kind: ItemKind.purchased,
          stockUnit: 'kg',
          tracking: Tracking.batch,
          gstRate: di(5),
        ),
        const [],
      );
      await db.setStandardCost(id, d('30.468750'));
      final row = await (db.select(db.items)..where((i) => i.id.equals(id))).getSingle();
      expect(row.standardCost, d('30.46875'));
      await db.close();
    });

    test('sample bakery reproduces golden F1/F2 from the database', () async {
      final db = memoryDb();
      await loadSampleBakery(db);
      final store = await readyStore(db);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final bread = store.activeItems.firstWhere((i) => i.name.startsWith('Bread loaf'));
      final dough = store.activeItems.firstWhere((i) => i.name == 'Bread dough');
      final coster = FormulaCoster(store);
      expect(fixed(coster.cost(store.buildFormula(store.formulaForItem(dough.id)!)).total, 2), '467.72');
      expect(fixed(coster.unitCostOf('${bread.id}'), 4), '20.6931');
      store.dispose();
      await db.close();
    });

    test('F3 besan ladoo: counted pieces give exact cost per piece', () async {
      final db = memoryDb();
      Future<int> buy(String name, String cost) => db.saveItem(
        ItemsCompanion.insert(
          name: name,
          kind: ItemKind.purchased,
          stockUnit: 'kg',
          tracking: Tracking.none,
          gstRate: di(5),
          standardCost: Value(d(cost)),
        ),
        const [],
      );
      final besan = await buy('Besan', '120');
      final sugar = await buy('Sugar', '90');
      final ghee = await buy('Ghee A2', '999');
      final raisin = await buy('Raisin', '650');
      final ladoo = await db.saveItem(
        ItemsCompanion.insert(
          name: 'Besan Ladoo',
          kind: ItemKind.manufactured,
          stockUnit: 'kg',
          tracking: Tracking.none,
          gstRate: di(5),
        ),
        const [],
      );
      final f = await db.createFormula(ladoo, one, 'kg');
      await db.addFormulaLine(f, besan, one, 'kg');
      await db.addFormulaLine(f, sugar, di(750), 'g');
      await db.addFormulaLine(f, ghee, di(600), 'g');
      await db.addFormulaLine(f, raisin, one, 'g');
      final store = await readyStore(db);
      Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));
      FormulaCost costNow() => FormulaCoster(store).cost(store.buildFormula(store.formulaForItem(ladoo)!));

      // From ingredients at 100%: 2.351 kg, ₹334.9851/kg
      await db.updateFormula(f, const FormulasCompanion(outputMode: Value(OutputMode.fromIngredients)));
      await settle();
      expect(fixed(costNow().unitCost, 4), '334.9851');

      // At 97% yield the batch cost is spread over 2.28047 kg
      await db.updateFormula(f, FormulasCompanion(yieldPct: Value(di(97))));
      await settle();
      expect(fixed(costNow().unitCost, 4), '345.3455');

      // Counted: 80 ladoos → ₹787.55 / 80 = ₹9.844375 each, whatever the yield
      await db.updateFormula(
        f,
        FormulasCompanion(
          outputMode: const Value(OutputMode.counted),
          outputUnit: const Value('pcs'),
          outputQty: Value(di(80)),
        ),
      );
      await settle();
      final c = costNow();
      expect(fixed(c.total, 2), '787.55');
      final conv = store.converter(ladoo);
      expect(fixed(costPerUnit(c.unitCost, Units.pcs, conv), 6), '9.844375');
      // weight estimate: 2351 g × 97% = 2280.47 g / 80 = 28.505875 g per piece
      expect(fixed(store.countedPieceGrams(store.formulaForItem(ladoo)!)!, 4), '28.5059');
      store.dispose();
      await db.close();
    });

    test('saving an item replaces its conversions', () async {
      final db = memoryDb();
      final id = await db.saveItem(
        ItemsCompanion.insert(
          name: 'Oil',
          kind: ItemKind.purchased,
          stockUnit: 'l',
          tracking: Tracking.none,
          gstRate: di(5),
        ),
        [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'l', toQty: d('0.92'), toUnit: 'kg')],
      );
      expect((await db.conversionsFor(id)).length, 1);
      await db.saveItem(ItemsCompanion(id: Value(id)), const []);
      expect(await db.conversionsFor(id), isEmpty);
      await db.close();
    });
  });

  testWidgets('first launch, a mobile shop: no industry, no food, serial numbers and warranty', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = memoryDb();
    final store = RiekiStore(db);
    Future<void> settleDb([int ms = 100]) async {
      await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
      await tester.pump();
    }

    await tester.pumpWidget(RiekiApp(store: store));
    await settleDb();
    await tester.enterText(find.byType(TextField).first, 'Om Mobiles');
    await tester.tap(find.text('I buy and sell goods'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    // A seller is asked about stock, and never about recipe words.
    expect(find.text('Do you keep stock?'), findsOneWidget);
    expect(find.text('What do you call it?'), findsNothing);
    await tester.tap(find.text('Serial / IMEI numbers'));
    await tester.tap(find.text('Warranty'));
    await tester.pump();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.widgetWithText(TextField, 'GSTIN (optional)'), '27AAPFU0939F1ZV');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Your Rieki is ready'), findsOneWidget);
    expect(find.text('Explore with a sample bakery first'), findsNothing);
    await tester.ensureVisible(find.text('Start using Rieki'));
    await tester.pump();
    await tester.tap(find.text('Start using Rieki'));
    for (var i = 0; i < 10; i++) {
      await settleDb(50);
    }
    final b = store.business!;
    expect(b.type, BusinessType.reseller);
    expect(b.switches, 'serials,warranty,words=recipe');
    expect(b.packId, 'shop');
    expect(store.pack.foodLabels, isFalse);
    expect(store.pack.labelRules.licence, '');
    expect(store.pack.serials, isTrue);
    expect(store.pack.production, isFalse);
    expect(store.uses(Module.making), isFalse);
    expect(store.items, isEmpty);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });

  testWidgets('first launch: wizard → sample bakery → golden numbers on screen', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = memoryDb();
    final store = RiekiStore(db);
    Future<void> settleDb([int ms = 100]) async {
      await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
      await tester.pump();
    }

    await tester.pumpWidget(RiekiApp(store: store));
    await settleDb();
    expect(find.text('Welcome to Rieki'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, 'Sai Bakers');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    // What applies (no industry list, docs/04): plain switches.
    expect(find.text('Which industry fits best?'), findsNothing);
    expect(find.text('Do you want to know your real profit?'), findsOneWidget);
    expect(find.text('Do you print packing labels?'), findsOneWidget);
    expect(find.text('Pure veg'), findsNothing);
    await tester.tap(find.text('I sell food'));
    await tester.pump();
    // Food: must say veg / non-veg before going on.
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
    await tester.tap(find.text('Pure veg'));
    await tester.pump();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    // GST: the state is asked, never assumed; a GSTIN fills it in.
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, 'GSTIN (optional)'), '27AAPFU0939F1ZV');
    await tester.pump();
    expect(find.text('27 · Maharashtra'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Your Rieki is ready'), findsOneWidget);
    // The everyday flow for a maker, in the Home checklist's order.
    expect(find.text('How you will use Rieki'), findsOneWidget);
    for (final s in ['Add your raw materials', 'Write the recipe', 'Enter your purchase bills', 'Make a batch', 'Sell with a bill', 'See your profit']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.text('Start empty (recommended)'), findsOneWidget);
    await tester.ensureVisible(find.text('Explore with a sample bakery first'));
    await tester.pump();
    await tester.tap(find.text('Explore with a sample bakery first'));
    await tester.pump();
    await tester.ensureVisible(find.text('Start using Rieki'));
    await tester.pump();
    await tester.tap(find.text('Start using Rieki'));
    for (var i = 0; i < 10; i++) {
      await settleDb(50);
    }
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Namaste, Sai Bakers'), findsOneWidget);
    expect(store.business!.diet, Diet.veg);
    expect(store.business!.modules, 'billing,stock,making,costing,labels,credit');
    expect(store.business!.switches, 'food,expiry,words=recipe');
    expect(store.business!.packId, 'food'); // for devices still on an older Rieki
    expect(store.pack.inputTerm, 'ingredients');

    await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Recipes')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bread loaf 400 g'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('₹20.69'), findsOneWidget); // golden F2
    expect(find.text('exact: ₹20.693061'), findsOneWidget);
    // 30% margin on full cost (₹41 before GST, as before) + 5% GST, rounded up
    // to the rupee the customer pays — a real margin of 32%.
    expect(find.text('₹44.00 · 32% margin'), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Items')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Maida'), findsOneWidget);
    // Items list (1.2): the same golden cost, shown as "Cost ₹20.69 per piece".
    expect(find.text('Cost ₹20.69'), findsOneWidget);

    // Tear down: remove the UI, stop listening, flush the database's
    // zero-length stream timers. The in-memory database is then discarded.
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('Android Back: returns to previous section, never closes from a section', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = memoryDb();
    final store = RiekiStore(db);
    loadSampleBakery(db).then(
      (_) => db.saveBusiness(
        BusinessesCompanion.insert(
          name: 'Sai Bakers',
          type: BusinessType.manufacturer,
          gstScheme: GstScheme.regular,
          stateCode: '27',
          packId: 'food',
        ),
      ),
    );
    await tester.pumpWidget(RiekiApp(store: store));
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Getting started'), findsOneWidget);

    // Home → Money received → Customers
    await tester.tap(find.text('Money received'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Getting started'), findsNothing);

    // Back → Home (app stays open)
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Getting started'), findsOneWidget);

    // Back on Home → asks to press again
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Press back again to exit'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(const Duration(seconds: 3));
  }, timeout: const Timeout(Duration(seconds: 60)));
}
