import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/labels/label_pdf.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

// Packing labels (docs R25): every FSSAI / Legal Metrology field from data
// Rieki already has; PDFs saved to test/screens for a look.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('Kaju Katli label: ingredients heaviest first, allergens from the recipe, MRP, unit price, dates', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'Nisargalahari',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
        diet: const Value(Diet.veg),
        fssaiNo: const Value('11521999000123'),
        address: const Value('Shop 4, Market Road, Pune 411001'),
        phone: const Value('9890000000'),
      ),
    );
    Future<int> item(String n, {ItemKind kind = ItemKind.purchased}) =>
        db.saveItem(ItemsCompanion.insert(name: n, kind: kind, stockUnit: 'kg', tracking: Tracking.none, gstRate: zero), const []);
    final kaju = await item('Kaju W-320');
    final sugar = await item('Sugar');
    final ghee = await item('Ghee');
    final silver = await item('Chandi varq');
    final katli = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Kaju Katli',
        kind: ItemKind.manufactured,
        stockUnit: 'kg',
        tracking: Tracking.batch,
        gstRate: d('5'),
        salePrice: Value(d('960')), // per kg, before GST
        expiryTracked: const Value(true),
        shelfLifeDays: const Value(15),
        packQty: Value(d('250')),
        packUnit: const Value('g'),
        storage: const Value('Store in a cool, dry place. Refrigerate after opening.'),
        gtin: const Value('2000000000053'),
      ),
      const [],
    );
    final f = await db.createFormula(katli, d('1.4'), 'kg');
    await db.addFormulaLine(f, sugar, d('500'), 'g');
    await db.addFormulaLine(f, kaju, one, 'kg');
    await db.addFormulaLine(f, ghee, d('50'), 'g');
    await db.addFormulaLine(f, silver, d('2'), 'g');
    final store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    await settle();

    final it = store.item(katli)!;
    final l = store.labels.labelFor(it, batchNo: 'B251111', madeOn: DateTime(2026, 11, 11));
    expect(l.ingredients, 'Kaju W-320, Sugar, Ghee, Chandi varq');
    expect(l.allergens, ['Milk', 'Tree nuts']); // ghee → milk, kaju → nuts
    expect(l.netQty, '250 g');
    expect(l.mrp, d('252')); // 960 × 0.25 kg × 1.05
    expect(l.unitPrice, '₹1.01 per g'); // 252 / 250 = 1.008
    expect(l.useBy, DateTime(2026, 11, 26));
    expect(l.mark, FoodMark.veg);
    expect(l.missing, isEmpty);

    Directory('test/screens').createSync(recursive: true);
    for (final s in [LabelSize.l100x75, LabelSize.l50x25, LabelSize.a4x21]) {
      final bytes = await buildLabelsPdf(l, s, 4, skip: s == LabelSize.a4x21 ? 2 : 0);
      expect(bytes.length, greaterThan(1000));
      File('test/screens/demo_label_${s.name}.pdf').writeAsBytesSync(bytes);
    }
    store.dispose();
    await db.close();
  });
}
