import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/dashboard/dashboard_screen.dart';
import 'package:rieki/features/items/item_editor.dart';
import 'package:rieki_core/rieki_core.dart';

// Home checklist: 3 raw materials completes the step, but you can keep adding.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('raw materials step done at 3, "Add more" stays', (tester) async {
    tester.view.physicalSize = const Size(600, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    for (final n in ['Maida', 'Sugar', 'Ghee']) {
      db.saveItem(ItemsCompanion.insert(name: n, kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)), const []);
    }
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: DashboardScreen())))));
    await flush();
    expect(find.text('Add your raw materials (3 added)'), findsOneWidget);
    expect(find.text('Add more'), findsOneWidget);
    expect(find.text('Enter stock'), findsOneWidget); // the next step is ready too
    await tester.tap(find.text('Add more'));
    await tester.pumpAndSettle();
    expect(find.byType(ItemEditor), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
