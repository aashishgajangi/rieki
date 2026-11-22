import 'dart:io';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/purchase/purchase_screen.dart';
import 'package:rieki_core/rieki_core.dart';

// Owner testing 2026-11-22 (Pixel 6a): Back threw away a half-entered
// purchase bill without asking, and the rate started empty although the
// item's cost was known.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
  });

  testWidgets('picking an item fills its cost; Back asks before discarding the bill', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'B', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    db.saveItem(
      ItemsCompanion.insert(
        name: 'Besan',
        kind: ItemKind.purchased,
        stockUnit: 'kg',
        tracking: Tracking.none,
        gstRate: di(5),
        standardCost: Value(di(90)),
      ),
      const [],
    );
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await flush(8);
    await tester.pumpWidget(
      AppScope(
        store: store,
        child: MaterialApp(
          home: Builder(
            builder: (c) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const PurchaseEditor())),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await flush();
    expect(find.text('New purchase'), findsOneWidget);

    // An empty bill closes at once.
    await tester.binding.handlePopRoute();
    await flush(12);
    expect(find.text('New purchase'), findsNothing);

    await tester.tap(find.text('open'));
    await flush();
    await tester.tap(find.byType(DropdownMenu<int>));
    await flush(2);
    await tester.enterText(find.byType(DropdownMenu<int>), 'Bes');
    await flush(2);
    await tester.tap(find.text('Besan').last);
    await flush();
    // The item's cost is filled in as the rate.
    expect(find.text('90'), findsOneWidget);

    // Back now asks; "Keep editing" keeps the bill.
    await tester.binding.handlePopRoute();
    await flush();
    expect(find.text('Discard this bill?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await flush();
    expect(find.text('New purchase'), findsOneWidget);
    expect(find.text('90'), findsOneWidget);

    // "Discard" closes it.
    await tester.binding.handlePopRoute();
    await flush();
    await tester.tap(find.text('Discard'));
    await flush(12);
    expect(find.text('New purchase'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
