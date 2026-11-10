import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';

/// Loads the sample bakery used by golden cases F1/F2 (docs R5) so a new
/// user can explore with realistic data. Safe to delete afterwards.
Future<void> loadSampleBakery(AppDatabase db) => db.transaction(() async {
  Future<int> item(
    String name,
    ItemKind kind,
    String unit,
    String category, {
    Rational? cost,
    String gst = '5',
    List<ItemConversionsCompanion> conv = const [],
  }) {
    return db.saveItem(
      ItemsCompanion.insert(
        name: name,
        kind: kind,
        stockUnit: unit,
        category: Value(category),
        tracking: kind == ItemKind.purchased ? Tracking.batch : Tracking.none,
        expiryTracked: Value(category == 'Raw material'),
        gstRate: d(gst),
        standardCost: Value(cost),
      ),
      conv,
    );
  }

  final maida = await item(
    'Maida',
    ItemKind.purchased,
    'kg',
    'Raw material',
    cost: di(30),
    conv: [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'bag', toQty: di(50), toUnit: 'kg')],
  );
  final sugar = await item('Sugar', ItemKind.purchased, 'kg', 'Raw material', cost: di(42));
  final yeast = await item('Yeast', ItemKind.purchased, 'kg', 'Raw material', cost: di(200));
  final salt = await item('Salt', ItemKind.purchased, 'kg', 'Raw material', cost: di(20), gst: '0');
  final oil = await item(
    'Refined oil',
    ItemKind.purchased,
    'l',
    'Raw material',
    cost: di(150),
    conv: [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'l', toQty: d('0.92'), toUnit: 'kg')],
  );
  final water = await item(
    'Water',
    ItemKind.purchased,
    'l',
    'Raw material',
    cost: zero,
    gst: '0',
    conv: [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'l', toQty: one, toUnit: 'kg')],
  );
  final pouch = await item('Bread pouch', ItemKind.purchased, 'pcs', 'Packing material', cost: d('1.50'), gst: '18');
  final dough = await item('Bread dough', ItemKind.manufactured, 'kg', 'Semi-finished');
  final bread = await item('Bread loaf 400 g', ItemKind.manufactured, 'pcs', 'Finished goods');

  final fDough = await db.createFormula(dough, di(16), 'kg');
  final maidaLine = await db.addFormulaLine(fDough, maida, di(10), 'kg');
  await db.updateFormulaLine(maidaLine, FormulaLinesCompanion(wastagePct: Value(di(2))));
  await db.addFormulaLine(fDough, sugar, di(800), 'g');
  await db.addFormulaLine(fDough, yeast, di(200), 'g');
  await db.addFormulaLine(fDough, salt, di(150), 'g');
  await db.addFormulaLine(fDough, oil, di(500), 'ml');
  await db.addFormulaLine(fDough, water, d('4.39'), 'l');
  // 11.61 kg + 4.39 kg water = 16 kg → output from ingredients at 100%.
  await db.updateFormula(fDough, const FormulasCompanion(outputMode: Value(OutputMode.fromIngredients)));
  await db.addDirectCost(fDough, 'Mixer power', di(10), false);

  await db.setPieceWeight(bread, di(400));
  final fBread = await db.createFormula(bread, di(40), 'pcs');
  await db.updateFormula(fBread, FormulasCompanion(overheadPerUnit: Value(di(8))));
  await db.addFormulaLine(fBread, dough, di(16), 'kg');
  await db.addFormulaLine(fBread, pouch, di(40), 'pcs');
  await db.addDirectCost(fBread, 'Label', d('0.50'), true);
  await db.addDirectCost(fBread, 'Baking gas', di(80), false);
  await db.addDirectCost(fBread, 'Labour', di(200), false);

  await db.saveSupplier(
    SuppliersCompanion.insert(name: 'Shree Flour Mills', phone: const Value('9800000000'), leadDays: const Value(2)),
  );
});


/// Names the sample bakery adds (items, then its supplier).
const sampleItemNames = [
  'Maida', 'Sugar', 'Yeast', 'Salt', 'Refined oil', 'Water', 'Bread pouch', 'Bread dough', 'Bread loaf 400 g',
];
const sampleSupplier = 'Shree Flour Mills';

/// True while sample items are still in the book (not removed/archived).
bool hasSampleData(List<ItemRow> items) =>
    items.where((i) => !i.archived && sampleItemNames.contains(i.name)).length >= 3;

/// Removes the sample bakery without touching the owner's own work: sample
/// recipes go unless a batch was recorded with them; sample items are hidden
/// (archived) unless the owner's own recipes, stock or bills use them; the
/// sample supplier goes unless it has bills. Returns how many items it hid.
Future<int> removeSampleData(AppDatabase db) => db.transaction(() async {
  Future<bool> used(String sql, int id) async =>
      (await db.customSelect(sql, variables: [Variable.withInt(id)]).get()).isNotEmpty;
  final items = await (db.select(db.items)..where((i) => i.name.isIn(sampleItemNames))).get();
  final ids = {for (final i in items) i.id};
  // Sample recipes (their output is a sample item) without recorded batches.
  for (final f in await db.select(db.formulas).get()) {
    if (!ids.contains(f.outputItemId)) continue;
    if (await used('SELECT 1 FROM production_runs WHERE formula_id = ? LIMIT 1', f.id)) continue;
    await db.deleteFormula(f.id);
  }
  var hidden = 0;
  for (final i in items) {
    final keep = await used('SELECT 1 FROM stock_movements WHERE item_id = ? LIMIT 1', i.id) ||
        await used('SELECT 1 FROM sale_lines WHERE item_id = ? LIMIT 1', i.id) ||
        await used('SELECT 1 FROM purchase_bill_lines WHERE item_id = ? LIMIT 1', i.id) ||
        await used('SELECT 1 FROM formula_lines WHERE item_id = ? LIMIT 1', i.id) ||
        await used('SELECT 1 FROM formulas WHERE output_item_id = ? LIMIT 1', i.id);
    if (keep) continue;
    await (db.update(db.items)..where((x) => x.id.equals(i.id))).write(const ItemsCompanion(archived: Value(true)));
    hidden++;
  }
  final sup = await (db.select(db.suppliers)..where((x) => x.name.equals(sampleSupplier))).getSingleOrNull();
  if (sup != null && !await used('SELECT 1 FROM purchase_bills WHERE supplier_id = ? LIMIT 1', sup.id)) {
    await (db.delete(db.itemAliases)..where((a) => a.supplierId.equals(sup.id))).go();
    await (db.delete(db.suppliers)..where((x) => x.id.equals(sup.id))).go();
  }
  return hidden;
});
