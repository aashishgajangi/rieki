import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/recipes/recipe_costing_screen.dart' show changeLineUnit;
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('changing a recipe line from kg to g keeps the same amount', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await loadSampleBakery(db);
    final store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    final sugar = store.items.firstWhere((i) => i.name == 'Sugar');
    final line = store.formulaLines.firstWhere((l) => l.itemId == sugar.id);
    final before = line.qty;
    final unit = line.unit;
    await changeLineUnit(store, line, unit == 'kg' ? 'g' : 'kg');
    await settle();
    final after = store.formulaLines.firstWhere((l) => l.id == line.id);
    expect(after.unit, unit == 'kg' ? 'g' : 'kg');
    expect(after.qty, unit == 'kg' ? before * di(1000) : before / di(1000));
    store.dispose();
    await db.close();
  });

  test('remove sample data keeps what the owner uses', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await loadSampleBakery(db);
    final store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    expect(hasSampleData(store.items), isTrue);
    // The owner makes their own recipe using the sample Sugar.
    final ladoo = await db.saveItem(
      ItemsCompanion.insert(name: 'Besan Ladoo', kind: ItemKind.manufactured, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(5)),
      const [],
    );
    final f = await db.createFormula(ladoo, di(40), 'pcs');
    await db.addFormulaLine(f, store.items.firstWhere((i) => i.name == 'Sugar').id, di(1), 'kg');
    final hidden = await removeSampleData(db);
    await settle();
    expect(hidden, sampleItemNames.length - 1); // Sugar stays: the owner's recipe uses it
    expect(store.activeItems.map((i) => i.name), containsAll(['Sugar', 'Besan Ladoo']));
    expect(store.activeItems.any((i) => i.name == 'Maida'), isFalse);
    expect(store.formulas.map((x) => x.id), [f]); // sample recipes gone, owner's kept
    expect(store.suppliers.any((s) => s.name == sampleSupplier), isFalse);
    expect(hasSampleData(store.items), isFalse);
    store.dispose();
    await db.close();
  });
}
