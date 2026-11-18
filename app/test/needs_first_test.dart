import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/production/production_screen.dart';
import 'package:rieki_core/rieki_core.dart';

// Master plan §4.4 "complete this first": a batch with an ingredient short
// lists it with direct fixes, and Record stays locked until it is in stock.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('batch: short ingredient → checklist with fixes; stock arrives → ready', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    late int besan, ladoo, f;
    Future<void> setup() async {
      await db.saveBusiness(
        BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
      );
      besan = await db.saveItem(
        ItemsCompanion.insert(name: 'Besan', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5), standardCost: Value(di(90))),
        const [],
      );
      ladoo = await db.saveItem(
        ItemsCompanion.insert(name: 'Besan ladoo', kind: ItemKind.manufactured, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
        const [],
      );
      f = await db.createFormula(ladoo, di(2), 'kg');
      await db.addFormulaLine(f, besan, one, 'kg');
    }

    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    setup();
    await flush(10);
    await tester.pumpWidget(AppScope(store: store, child: MaterialApp(home: RunEditor(formulaId: f))));
    await flush();
    expect(find.text('Complete this first'), findsOneWidget);
    expect(find.textContaining('Besan: need 1 kg, stock 0'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Add purchase'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Count stock'), findsOneWidget);
    FilledButton record() => tester.widget<FilledButton>(find.ancestor(of: find.text('Record'), matching: find.byWidgetPredicate((w) => w is FilledButton)));
    expect(record().onPressed, isNull);

    store.stock.recordCount(besan, di(5));
    await flush();
    expect(find.text('Complete this first'), findsNothing);
    expect(record().onPressed, isNotNull);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
