import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/items/item_editor.dart';
import 'package:rieki_core/rieki_core.dart';

// FSSAI basics: veg mark from the business, barcode numbers checked.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('pure veg business: items are veg; wrong barcode refused; shop code works and is found', (tester) async {
    tester.view.physicalSize = const Size(600, 3400);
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
        diet: const Value(Diet.veg),
        fssaiNo: const Value('11521999000123'),
      ),
    );
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: ItemEditor())));
    await flush();
    await tester.enterText(find.widgetWithText(TextField, 'Item name'), 'Kaju Katli');
    await tester.tap(find.text('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Veg (your business is pure veg)'), findsOneWidget);
    final code = find.widgetWithText(TextField, 'Barcode number — GTIN / EAN (optional)');
    await tester.enterText(code, '8901063010032'); // last digit wrong
    await tester.tap(find.text('Save'));
    await flush();
    expect(find.textContaining('is not right'), findsOneWidget);
    expect(store.items, isEmpty);

    await tester.tap(find.text('Make shop code'));
    await tester.pump();
    final made = tester.widget<TextField>(code).controller!.text;
    expect(made, startsWith('200'));
    expect(validGtin(made), isTrue);
    await tester.tap(find.text('Save'));
    await flush();
    final item = store.items.single;
    expect(item.gtin, made);
    expect(store.foodMarkOf(item), FoodMark.veg);
    expect(store.itemByGtin(made)?.id, item.id);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
