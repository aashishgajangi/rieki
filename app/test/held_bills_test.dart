import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart' show saleDraftFromJson, saleDraftToJson;
import 'package:rieki/features/billing/billing_screen.dart' show ProductTile;
import 'package:rieki/shell.dart';
import 'package:rieki_core/rieki_core.dart';

// 1.3 "Hold bill": park a bill, serve the next customer, resume it later.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
  });

  test('a bill as JSON (held bills and sync) comes back exactly, bill discount included', () {
    final draft = SaleDraft()
      ..customerId = 7
      ..channelId = 2
      ..pricesIncludeTax = false
      ..notes = 'Deliver after 5'
      ..discount = di(10)
      ..discountPercent = true;
    draft.lines
      ..add(SaleLineDraft()
        ..itemId = 1
        ..qty = di(250)
        ..unit = 'g'
        ..price = d('0.452381')
        ..discount = d('2.5')
        ..gstRate = di(5))
      ..add(SaleLineDraft()
        ..itemId = 2
        ..qty = di(2)
        ..unit = 'box'
        ..price = di(130)
        ..gstRate = di(5));
    final back = saleDraftFromJson(jsonDecode(jsonEncode(saleDraftToJson(draft))) as Map<String, Object?>);
    expect(jsonEncode(saleDraftToJson(back)), jsonEncode(saleDraftToJson(draft)));
    expect(back.discount, di(10));
    expect(back.discountPercent, isTrue);
    expect(back.lines.first.price, d('0.452381'));
    // A bill from a device before 1.3 has no bill discount: read as none.
    final old = saleDraftToJson(draft)..remove('billDisc')..remove('billDiscPct');
    expect(saleDraftFromJson(old).discount, zero);
  });

  testWidgets('hold, serve the next customer, resume — the other bill is held, none lost', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(BusinessesCompanion.insert(name: 'S', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'));
    for (final (n, p) in [('Pen', 10), ('Notebook', 60)]) {
      db.saveItem(
        ItemsCompanion.insert(name: n, kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(18),
            trackStock: const Value(false), salePrice: Value(priceBeforeGst(di(p), di(18)))),
        const [],
      );
    }
    final store = RiekiStore(db);
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    List<String> lines() {
      final state = tester.state(find.byWidgetPredicate((w) => w.runtimeType.toString() == 'BillingScreen'));
      return [for (final l in (state as dynamic).draft.lines as List) '${store.item(l.itemId as int)!.name} ${qtyText(l.qty as Rational)}'];
    }

    await flush(8);
    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: AppShell())));
    await flush();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Billing')));
    await flush();
    expect(find.byTooltip('Hold this bill (serve the next customer)'), findsNothing); // empty bill

    // Customer 1: three pens, then goes to fetch something.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.widgetWithText(ProductTile, 'Pen'));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.tap(find.byTooltip('Hold this bill (serve the next customer)'));
    await flush();
    expect(lines(), isEmpty);
    expect(store.heldBills.length, 1);
    expect(find.text('Held (1)'), findsOneWidget);

    // Customer 2: a notebook; then customer 1 is back.
    await tester.tap(find.widgetWithText(ProductTile, 'Notebook'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Held (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 items · held'), findsOneWidget);
    expect(find.text('₹30.00'), findsOneWidget); // three pens incl. GST
    await tester.tap(find.descendant(of: find.byType(ListTile), matching: find.textContaining('Bill held at')));
    await flush();
    expect(lines(), ['Pen 3']);
    // Customer 2's bill was held, not lost.
    expect(store.heldBills.length, 1);
    expect((jsonDecode(store.heldBills.single.draft)['lines'] as List).length, 1);

    // Delete the held bill: asked first; nothing was sold.
    await tester.tap(find.text('Held (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete held bill'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await flush();
    expect(store.heldBills, isEmpty);
    expect(store.sales, isEmpty);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
