import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/items/item_editor.dart';
import 'package:rieki_core/rieki_core.dart';

// GST is never silently 5%: a raw material may skip it (each bill brings its
// own rate), an item you sell must have the rate you charge chosen.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('raw material may skip GST; a product you make must choose it', (tester) async {
    tester.view.physicalSize = const Size(600, 3000); // the whole form on screen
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

    await tester.pumpWidget(AppScope(
      store: store,
      child: MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const ItemEditor())),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await flush();

    // Raw material: nothing chosen, "Not sure — skip" is selected; saves at 0%.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text("GST on the supplier's bill"), findsOneWidget);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '5%')).selected, isFalse);
    await tester.enterText(find.widgetWithText(TextField, 'Item name'), 'Maida');
    await tester.tap(find.text('Save'));
    await flush();
    expect(store.items.singleWhere((i) => i.name == 'Maida').gstRate, Rational.zero);

    // A product you make: refuses to save until a rate is chosen.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Item name'), 'Bread');
    // "What is this item?" → Product I make (docs/04 §4).
    await tester.tap(find.text('Raw material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Product I make').last);
    await tester.pumpAndSettle();
    expect(find.text('GST you charge customers'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await flush();
    expect(find.text('Choose the GST rate before saving'), findsOneWidget);
    expect(store.items.where((i) => i.name == 'Bread'), isEmpty);
    await tester.ensureVisible(find.text('5%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5%'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await flush();
    expect(store.items.singleWhere((i) => i.name == 'Bread').gstRate, di(5));

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
