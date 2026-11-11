import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/labels/label_screen.dart';
import 'package:rieki_core/rieki_core.dart';

// The label screen says exactly what is still missing for an FSSAI label.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('missing details are listed; complete product shows all filled in', (tester) async {
    tester.view.physicalSize = const Size(500, 1400); // phone: preview is on its own tab
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    db.saveItem(
      ItemsCompanion.insert(name: 'Besan Ladoo', kind: ItemKind.manufactured, stockUnit: 'kg', tracking: Tracking.none, gstRate: d('5'), salePrice: Value(d('400'))),
      const [],
    );
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: LabelScreen(itemId: 1))));
    await flush();
    expect(find.text('Still missing on the label:'), findsOneWidget);
    expect(find.textContaining('net quantity'), findsOneWidget);
    expect(find.textContaining('FSSAI licence number'), findsOneWidget);

    db.update(db.businesses).write(const BusinessesCompanion(
      fssaiNo: Value('11521999000123'),
      address: Value('Pune'),
      diet: Value(Diet.veg),
    ));
    (db.update(db.items)..where((i) => i.id.equals(1))).write(ItemsCompanion(
      packQty: Value(d('500')),
      packUnit: const Value('g'),
      shelfLifeDays: const Value(20),
      ingredientsText: const Value('Besan, Sugar, Ghee'),
    ));
    await flush();
    expect(find.text('✓ All FSSAI label details are filled in.'), findsOneWidget);
    expect(store.labels.mrpOf(store.item(1)!), d('210')); // 400 × 0.5 × 1.05

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
