import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/production_service.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late RiekiStore store;

  Future<void> start() async {
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
  }

  Future<int> buyItem(String name, String cost, {String unit = 'kg'}) => db.saveItem(
    ItemsCompanion.insert(
      name: name,
      kind: ItemKind.purchased,
      stockUnit: unit,
      tracking: Tracking.batch,
      gstRate: di(5),
      standardCost: Value(d(cost)),
    ),
    const [],
  );

  Future<void> purchase(List<(int, String, String)> lines) async {
    final p = PurchaseDraft()..date = DateTime(2026, 11, 1);
    p.lines.clear();
    for (final (id, qty, rate) in lines) {
      p.lines.add(
        PurchaseLineDraft()
          ..itemId = id
          ..qty = d(qty)
          ..unit = store.item(id)!.stockUnit
          ..rate = d(rate)
          ..gstRate = di(5),
      );
    }
    await store.stock.postPurchase(p);
    await settle();
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'Nisargalahari',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  test('PR-L1 ladoo run from real stock: ghee +20 g, 80 pieces', () async {
    final besan = await buyItem('Besan', '1');
    final sugar = await buyItem('Sugar', '1');
    final ghee = await buyItem('Ghee A2', '1');
    final raisin = await buyItem('Raisin', '1');
    final ladoo = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Besan Ladoo',
        kind: ItemKind.manufactured,
        stockUnit: 'pcs',
        tracking: Tracking.batch,
        gstRate: di(5),
        expiryTracked: const Value(true),
        shelfLifeDays: const Value(15),
      ),
      const [],
    );
    final f = await db.createFormula(ladoo, di(80), 'pcs');
    await db.updateFormula(f, const FormulasCompanion(outputMode: Value(OutputMode.counted)));
    await db.addFormulaLine(f, besan, one, 'kg');
    await db.addFormulaLine(f, sugar, di(750), 'g');
    await db.addFormulaLine(f, ghee, di(600), 'g');
    await db.addFormulaLine(f, raisin, one, 'g');
    await start();
    await purchase([(besan, '5', '120'), (sugar, '5', '90'), (ghee, '2', '999'), (raisin, '0.1', '650')]);

    final draft = RunDraft(f)
      ..date = DateTime(2026, 11, 6)
      ..actual[2] =
          di(620) // ghee in grams (line unit)
      ..outputQty = di(80);
    final preview = store.production.preview(draft);
    expect(fixed(preview.summary.totalCost, 2), '807.53');
    expect(store.movements.length, 4); // preview wrote nothing

    final runId = await store.production.post(draft);
    await settle();
    final run = store.runs.single;
    expect(run.id, runId);
    expect(fixed(run.totalCost, 2), '807.53');
    expect(fixed(run.totalCost / run.outputStockQty, 6), '10.094125');
    expect(fixed(run.standardUnitCost, 6), '9.844375');
    expect(store.inventory.onHand('$ghee'), d('1.38'));
    expect(store.inventory.onHand('$ladoo'), di(80));
    expect(fixed(store.inventory.averageCost('$ladoo')!, 6), '10.094125');
    expect(store.nearestExpiry(ladoo), DateTime(2026, 11, 21)); // 15-day shelf life
    expect(store.lot(run.lotId)!.batchNo, 'B261106-1');

    // Sell/write off 1 ladoo → batch is used → run can no longer be reversed.
    await store.stock.writeOff(ladoo, one, note: 'tasting');
    await settle();
    await expectLater(store.production.reverse(runId), throwsArgumentError);
  });

  test('bread with no dough in stock: dough is made in the same step', () async {
    await loadSampleBakery(db);
    await start();
    final ids = {for (final i in store.items) i.name: i.id};
    await purchase([
      (ids['Maida']!, '50', '30'),
      (ids['Sugar']!, '10', '42'),
      (ids['Yeast']!, '1', '200'),
      (ids['Salt']!, '5', '20'),
      (ids['Refined oil']!, '5', '150'),
      (ids['Water']!, '100', '0'),
      (ids['Bread pouch']!, '200', '1.5'),
    ]);
    final breadF = store.formulaForItem(ids['Bread loaf 400 g']!)!;
    final draft = RunDraft(breadF.id)..date = DateTime(2026, 11, 6);
    final runId = await store.production.post(draft);
    await settle();

    expect(store.runs.length, 2); // bread + dough made on the fly
    final dough = store.runs.firstWhere((r) => r.parentRunId == runId);
    expect(fixed(dough.totalCost, 2), '467.72'); // golden F1 with stock at the same prices
    final bread = store.runs.firstWhere((r) => r.id == runId);
    expect(fixed(bread.totalCost, 2), '827.72'); // golden F2
    expect(store.inventory.onHand('${ids['Bread dough']}'), zero); // all dough used
    expect(store.inventory.onHand('${ids['Bread loaf 400 g']}'), di(40));
    expect(fixed(store.inventory.onHand('${ids['Maida']}'), 6), fixed(di(50) - di(10) / d('0.98'), 6));

    // Reversal undoes both runs and restores raw material exactly.
    await store.production.reverse(runId);
    await settle();
    expect(store.runs.every((r) => r.reversed), isTrue);
    expect(store.inventory.onHand('${ids['Maida']}'), di(50));
    expect(store.inventory.onHand('${ids['Bread loaf 400 g']}'), zero);
    expect(fixed(store.inventory.onHandValue('${ids['Maida']}'), 2), '1500.00');
  });

  test('not enough stock → clear error, nothing written', () async {
    final besan = await buyItem('Besan', '120');
    final ladoo = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Ladoo',
        kind: ItemKind.manufactured,
        stockUnit: 'pcs',
        tracking: Tracking.none,
        gstRate: di(5),
      ),
      const [],
    );
    final f = await db.createFormula(ladoo, di(40), 'pcs');
    await db.addFormulaLine(f, besan, one, 'kg');
    await start();
    await purchase([(besan, '0.5', '120')]);
    await expectLater(store.production.post(RunDraft(f)), throwsA(isA<InsufficientStock>()));
    await settle();
    expect(store.runs, isEmpty);
    expect(store.inventory.onHand('$besan'), d('0.5'));
  });

  test('batch yield: weighed output ÷ net ingredient weight (docs R5a)', () async {
    final besan = await buyItem('Besan', '1');
    final sugar = await buyItem('Sugar', '1');
    final ladooKg = await db.saveItem(
      ItemsCompanion.insert(name: 'Ladoo loose', kind: ItemKind.manufactured, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
      const [],
    );
    final f = await db.createFormula(ladooKg, one, 'kg');
    await db.updateFormula(f, const FormulasCompanion(outputMode: Value(OutputMode.fromIngredients)));
    await db.addFormulaLine(f, besan, one, 'kg');
    await db.addFormulaLine(f, sugar, di(1500), 'g');
    await start();
    final row = store.formulas.single;
    final draft = RunDraft(f);
    expect(store.production.inputGrams(draft, row), di(2500));
    expect(store.production.defaultOutputQty(draft, row), d('2.5')); // 100% yield in the recipe
    // 2.4 kg came out → 96%.
    expect(store.production.runYieldPct(draft, row, d('2.4')), di(96));
    // The recipe learns it: next batch expects 2.4 kg.
    await db.updateFormula(f, FormulasCompanion(yieldPct: Value(di(96))));
    await settle();
    expect(store.production.defaultOutputQty(RunDraft(f), store.formulas.single), d('2.4'));
  });
}
