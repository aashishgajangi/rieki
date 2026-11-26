import 'dart:io';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/billing/billing_screen.dart' show ProductTile;
import 'package:rieki/shell.dart';
import 'package:rieki_core/rieki_core.dart';

// docs R1b at the counter: kaju by the kg and as a 250 g box at ₹130. The
// tile shows both prices; a tap asks which unit; each unit is its own line.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
  });

  testWidgets('item sold by kg and by box: both prices, choose the unit on tap', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      BusinessesCompanion.insert(name: 'S', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'retail'),
    );
    db.saveItem(
      ItemsCompanion.insert(
        name: 'Kaju',
        kind: ItemKind.purchased,
        stockUnit: 'kg',
        tracking: Tracking.none,
        gstRate: di(5),
        trackStock: const Value(false),
        salePrice: Value(priceBeforeGst(di(475), di(5))),
      ),
      [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'box', toQty: di(250), toUnit: 'g')],
      prices: [ItemUnitPricesCompanion.insert(itemId: 0, unit: 'box', price: priceBeforeGst(di(130), di(5)))],
    );
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await flush(8);
    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: AppShell())));
    await flush();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Billing')));
    await flush();
    expect(find.text('₹475.00/kg · ₹130.00/box'), findsOneWidget);

    Future<void> pick(String unit) async {
      await tester.tap(find.widgetWithText(ProductTile, 'Kaju'));
      await tester.pumpAndSettle();
      expect(find.text('= 0.25 kg'), findsOneWidget);
      await tester.tap(find.text(unit));
      await tester.pumpAndSettle();
    }

    await pick('1 box');
    await pick('1 box');
    await pick('1 kg');
    final store2 = store;
    final kaju = store2.items.single.id;
    // Read the draft through a preview of what the screen holds: two lines.
    final state = tester.state(find.byWidgetPredicate((w) => w.runtimeType.toString() == 'BillingScreen'));
    final lines = (state as dynamic).draft.lines as List;
    expect(lines.map((l) => '${l.unit} ${qtyText(l.qty)} ${inr(l.price)}'), ['box 2 ₹130.00', 'kg 1 ₹475.00']);
    expect(lines.every((l) => l.itemId == kaju), isTrue);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
