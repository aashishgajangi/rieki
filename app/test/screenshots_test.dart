// Renders key screens to PNG for visual review.
// Run: flutter test --update-goldens --tags screenshots
// Output: test/screens/*.png (git-ignored)
@Tags(['screenshots'])
library;
import 'package:rieki/features/settings/devices_screen.dart';
import 'package:rieki/sync/cloud.dart';
import 'package:rieki/sync/sync_controller.dart';

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;
import 'package:rieki/features/billing/billing_screen.dart' show ProductTile;
import 'package:rieki/features/items/import_items_screen.dart';
import 'package:rieki/features/purchase/purchase_screen.dart' show PurchaseEditor;
import 'package:rieki/import/bill_to_draft.dart';
import 'package:rieki/features/stock/stock_count_screen.dart';
import 'package:rieki/features/stock/stock_screen.dart' show StockDetail, StockScreen;
import 'package:rieki/features/suppliers/suppliers_screen.dart' show SupplierLedger;
import 'package:rieki/features/reports/export_screen.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/production_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/main.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/development/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('$dir/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<RiekiStore> pumpApp(WidgetTester tester, {bool sample = true, Size size = const Size(1440, 960), double dpr = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    await tester.runAsync(_loadFonts);
    final db = AppDatabase(NativeDatabase.memory());
    final store = RiekiStore(db);
    await tester.pumpWidget(RiekiApp(store: store));
    if (sample) {
      // Started in the test zone (like a button tap) and flushed below.
      loadSampleBakery(db).then(
        (_) => db.saveBusiness(
          BusinessesCompanion.insert(
            name: 'Nisargalahari Foods',
            type: BusinessType.manufacturer,
            gstScheme: GstScheme.regular,
            stateCode: '27',
            packId: 'food',
          ),
        ),
      );
    }
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 500));
    return store;
  }

  Future<void> teardown(WidgetTester tester, RiekiStore store) async {
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  }

  Future<void> goTo(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text(label)));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('wizard', (tester) async {
    final store = await pumpApp(tester, sample: false);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/01_wizard.png'));
    await teardown(tester, store);
  });

  testWidgets('screens', (tester) async {
    final store = await pumpApp(tester);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/02_home.png'));
    await goTo(tester, 'Items');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/03_items.png'));
    await tester.tap(find.text('Refined oil'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Edit item'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/04_item_editor.png'));
    await tester.tapAt(const Offset(200, 500)); // close panel
    await tester.pump(const Duration(milliseconds: 500));
    await goTo(tester, 'Recipes');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bread dough'));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/05_recipe_dough.png'));
    await tester.tap(find.text('Counted pieces'));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(find.byKey(const ValueKey('cnt1')), '50');
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/05c_counted.png'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bread loaf 400 g'));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/05b_recipe_bread.png'));
    await goTo(tester, 'Suppliers');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/06_suppliers.png'));

    // Post a purchase: maida 2 bags (one batch expiring soon) + sugar, freight.
    final maida = store.items.firstWhere((i) => i.name == 'Maida').id;
    final sugar = store.items.firstWhere((i) => i.name == 'Sugar').id;
    final draft = PurchaseDraft()
      ..supplierId = store.suppliers.first.id
      ..billNo = 'SFM-1042'
      ..date = DateTime.now().subtract(const Duration(days: 2));
    draft.lines
      ..clear()
      ..add(
        PurchaseLineDraft()
          ..itemId = maida
          ..qty = di(2)
          ..unit = 'bag'
          ..rate = di(1560)
          ..gstRate = di(5)
          ..batchNo = 'M-7781'
          ..expiry = DateTime.now().add(const Duration(days: 5)),
      )
      ..add(
        PurchaseLineDraft()
          ..itemId = sugar
          ..qty = di(50)
          ..unit = 'kg'
          ..rate = d('44.10')
          ..rateIncludesTax = true
          ..gstRate = di(5)
          ..expiry = DateTime.now().add(const Duration(days: 300)),
      );
    draft.charges.add(('Freight', di(250)));
    for (final (name, qty, rate) in [
      ('Yeast', '1', '200'),
      ('Salt', '5', '20'),
      ('Refined oil', '5', '150'),
      ('Water', '50', '0'),
      ('Bread pouch', '200', '1.5'),
    ]) {
      final it = store.items.firstWhere((i) => i.name == name);
      draft.lines.add(
        PurchaseLineDraft()
          ..itemId = it.id
          ..qty = d(qty)
          ..unit = it.stockUnit
          ..rate = d(rate)
          ..gstRate = it.gstRate
          ..expiry = it.expiryTracked ? DateTime.now().add(const Duration(days: 200)) : null,
      );
    }
    store.stock.postPurchase(draft);
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await goTo(tester, 'Purchase');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/08_purchases.png'));
    await tester.tap(find.widgetWithText(FilledButton, 'New purchase'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Post bill'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/09_purchase_editor.png'));
    Navigator.of(tester.element(find.text('Post bill'))).pop();
    await tester.pump(const Duration(milliseconds: 600));
    await goTo(tester, 'Stock');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/10_stock.png'));
    await tester.tap(find.text('Maida').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/11_stock_detail.png'));
    await tester.tapAt(const Offset(200, 500));
    await tester.pump(const Duration(milliseconds: 500));
    await goTo(tester, 'Recipes');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bread dough'));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/12_recipe_stock_costs.png'));
    // Production: open the editor for bread (dough will be made on the fly)
    await goTo(tester, 'Production');
    await tester.tap(find.widgetWithText(FilledButton, 'New batch'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bread loaf 400 g'));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/14_production_editor.png'));
    Navigator.of(tester.element(find.text('Record').last)).pop();
    await tester.pump(const Duration(milliseconds: 600));
    final breadF = store.formulaForItem(store.items.firstWhere((i) => i.name == 'Bread loaf 400 g').id)!;
    store.production.post(RunDraft(breadF.id)..outputQty = di(38));
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/15_production_list.png'));
    await tester.tap(find.textContaining('Bread loaf 400 g ·').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/16_production_detail.png'));
    await tester.tapAt(const Offset(200, 500));
    await tester.pump(const Duration(milliseconds: 500));
    // Billing: bread has a selling price; add 3 loaves
    final breadId = store.items.firstWhere((i) => i.name == 'Bread loaf 400 g').id;
    (store.db.update(
      store.db.items,
    )..where((i) => i.id.equals(breadId))).write(ItemsCompanion(salePrice: Value(di(30))));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await goTo(tester, 'Billing');
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.widgetWithText(ProductTile, 'Bread loaf 400 g').first);
      await tester.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/17_billing.png'));

    // Reports: post a bread sale + expenses + investment
    final sale = SaleDraft()..pricesIncludeTax = false;
    sale.lines.add(
      SaleLineDraft()
        ..itemId = breadId
        ..qty = di(30)
        ..unit = 'pcs'
        ..price = di(30)
        ..gstRate = di(5),
    );
    sale.paid[PayMode.cash] = di(945);
    store.salesSvc.post(sale);
    for (final (cat, amt, kind) in [
      ('Rent', '6000', ExpenseKind.expense),
      ('Electricity', '1200', ExpenseKind.expense),
      ('Machines & equipment', '150000', ExpenseKind.investment),
    ]) {
      store.db
          .into(store.db.expenses)
          .insert(
            ExpensesCompanion.insert(
              date: DateTime.now(),
              kind: kind,
              category: cat,
              amount: d(amt),
              mode: PayMode.cash,
            ),
          );
    }
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await goTo(tester, 'Reports');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/18_reports.png'));
    await tester.tap(find.text('Export for accountant'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    // Default period is last month; pick this month so the sample data shows.
    await tester.tap(find.descendant(of: find.byType(ExportScreen), matching: find.byType(ChoiceChip)).first);
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/18b_export.png'));
    await tester.tap(find.byTooltip('Ledger names for Tally'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/18c_tally_ledgers.png'));
    await tester.tap(find.text('Cancel'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pageBack();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await goTo(tester, 'Settings');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/13_settings.png'));
    await teardown(tester, store);
  });

  testWidgets('price history', (tester) async {
    final store = await pumpApp(tester, size: const Size(400, 860));
    final mill = store.suppliers.first.id;
    final maida = store.items.firstWhere((i) => i.name == 'Maida').id;
    final now = DateTime.now();
    Future<void> buy(int sup, int daysAgo, String no, String rate) {
      final p = PurchaseDraft()
        ..supplierId = sup
        ..billNo = no
        ..date = now.subtract(Duration(days: daysAgo));
      p.lines
        ..clear()
        ..add(
          PurchaseLineDraft()
            ..itemId = maida
            ..qty = di(2)
            ..unit = 'bag'
            ..rate = d(rate)
            ..gstRate = di(5),
        );
      return store.stock.postPurchase(p);
    }

    late int kumar;
    store.db.saveSupplier(SuppliersCompanion.insert(name: 'Kumar Traders')).then((k) {
      kumar = k;
      return buy(mill, 60, 'SFM-0990', '1480')
          .then((_) => buy(k, 30, 'KT-221', '1620'))
          .then((_) => buy(mill, 12, 'SFM-1018', '1525'))
          .then((_) => buy(k, 2, 'KT-240', '1590'));
    });
    for (var i = 0; i < 16; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => StockDetail(itemId: maida)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(find.text('Purchase prices'), 200, scrollable: find.byType(Scrollable).last);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -60));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/11b_price_history.png'));
    nav.push(MaterialPageRoute<void>(builder: (_) => SupplierLedger(supplierId: kumar)));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/06b_supplier_items.png'));
    await teardown(tester, store);
  });

  testWidgets('bill read: new items', (tester) async {
    final store = await pumpApp(tester, size: const Size(400, 860));
    final words = <BillWord>[
      for (final (i, line) in [
        'Delight Distributors',
        'Invoice No: DD/901   Date: 02/11/2026',
        'Description          Qty   Unit   Rate     Amount',
        'Cashew W240 1kg      2     Kgs    780.00   1,560.00',
        'Butter 500 g         4     Box    260.00   1,040.00',
        'Maida                10    kg     30.00    300.00',
        'Total                                      2,900.00',
      ].indexed)
        for (final m in RegExp(r'\S+').allMatches(line))
          BillWord(m[0]!, left: m.start * 10, right: m.end * 10, top: i * 20, bottom: i * 20 + 14),
    ];
    final d = billToDraft(store, readBill(words));
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
      MaterialPageRoute<void>(builder: (_) => PurchaseEditor(initial: d)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/09b_bill_read.png'));
    await tester.tap(find.text('Add 2 new items'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/09c_new_items.png'));
    await teardown(tester, store);
  });

  testWidgets('stock classes and count', (tester) async {
    final store = await pumpApp(tester, size: const Size(400, 860));
    final byName = {for (final i in store.items) i.name: i.id};
    store.stock.recordCounts({
      for (final (n, q) in [('Maida', '48'), ('Sugar', '20'), ('Bread pouch', '300'), ('Salt', '4')])
        if (byName[n] != null) byName[n]!: d(q),
    });
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: SafeArea(child: StockScreen()))));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/10b_stock_classes.png'));
    nav.push(MaterialPageRoute<void>(builder: (_) => const StockCountScreen(initial: StockClass.rawMaterial)));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.enterText(find.byType(TextField).first, '47.5');
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/10c_stock_count.png'));
    await teardown(tester, store);
  });

  testWidgets('phone', (tester) async {
    final store = await pumpApp(tester, size: const Size(400, 860));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07a_phone_home.png'));
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.more_horiz)));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07b_phone_more.png'));
    await tester.tap(find.descendant(of: find.byType(GridView), matching: find.text('Recipes')));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07_phone_recipe.png'));
    // Import preview with a new row, an update and a problem row.
    final csv = 'Name,Unit,GST %,Cost per unit,Category\nCashews,kg,5,780,Raw material\n'
        '${store.activeItems.firstWhere((i) => i.standardCost != null).name},,,999,\nCocoa,bag,5,,\n';
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
      MaterialPageRoute<void>(
        builder: (_) => ImportItemsScreen(preload: (Uint8List.fromList(utf8.encode(csv)), 'items.csv')),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07c_phone_import.png'));
    await teardown(tester, store);
  });
  testWidgets('phone dark', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final store = await pumpApp(tester, size: const Size(400, 860));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07g_phone_dark_home.png'));
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Billing')));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07h_phone_dark_billing.png'));
    await teardown(tester, store);
  });

  testWidgets('phone billing', (tester) async {
    final store = await pumpApp(tester, size: const Size(400, 860));
    // A small shop: prices on the bought goods, bread in stock.
    for (final i in store.activeItems) {
      (store.db.update(store.db.items)..where((x) => x.id.equals(i.id))).write(ItemsCompanion(salePrice: Value(di(30 + i.id * 7))));
    }
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    final bread = store.items.firstWhere((i) => i.name == 'Bread loaf 400 g').id;
    store.stock.recordCount(bread, di(40));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Billing')));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07d_phone_billing.png'));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.widgetWithText(ProductTile, 'Bread loaf 400 g').first);
      await tester.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07e_phone_billing_lines.png'));
    await tester.tap(find.text('Review bill'));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/07f_phone_bill.png'));
    await teardown(tester, store);
  });

  // Google Play phone screenshots: 1080 × 1920 (432 × 768 at 2.5×). The demo
  // bakery after a normal day: opening stock, a bread batch, a sale, expenses.
  // flutter test --tags screenshots --run-skipped --update-goldens test/screenshots_test.dart --plain-name 'play store'
  testWidgets('play store phone screenshots', (tester) async {
    const play = Size(1080, 1920);
    Future<void> settleUi([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    Future<void> flush([int n = 10]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<RiekiStore> demoDay() async {
      final store = await pumpApp(tester, size: play, dpr: 2.5);
      // Opening stock of every bought item that has a cost.
      store.stock.recordCounts({
        for (final i in store.activeItems)
          if (i.kind == ItemKind.purchased && i.standardCost != null)
            i.id: i.name == 'Bread pouch' ? di(500) : (i.stockUnit == 'pcs' ? di(200) : di(60)),
      });
      await flush();
      final bread = store.items.firstWhere((i) => i.name == 'Bread loaf 400 g');
      store.production.post(RunDraft(store.formulaForItem(bread.id)!.id)..outputQty = di(38));
      await flush();
      (store.db.update(store.db.items)..where((i) => i.id.equals(bread.id))).write(ItemsCompanion(salePrice: Value(di(45))));
      await flush(4);
      final sale = SaleDraft()..pricesIncludeTax = false;
      sale.lines.add(SaleLineDraft()
        ..itemId = bread.id
        ..qty = di(24)
        ..unit = 'pcs'
        ..price = di(45)
        ..gstRate = di(5));
      sale.paid[PayMode.cash] = di(1134);
      store.salesSvc.post(sale);
      await flush();
      return store;
    }

    Future<void> openMore(String label) async {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.more_horiz)));
      await settleUi();
      await tester.tap(find.descendant(of: find.byType(GridView), matching: find.text(label)));
      await settleUi(12);
    }

    var store = await demoDay();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/1_home.png'));
    await tester.tap(find.byType(NavigationDestination).at(1));
    await settleUi(8);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.widgetWithText(ProductTile, 'Bread loaf 400 g').first);
      await tester.pump(const Duration(milliseconds: 250));
    }
    await settleUi();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/2_billing.png'));
    await tester.tap(find.text('Review bill'));
    await settleUi();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/2b_review.png'));
    await teardown(tester, store);

    store = await demoDay();
    await openMore('Recipes');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bread loaf 400 g'));
    await settleUi();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/3_recipe_costing.png'));
    await teardown(tester, store);

    store = await demoDay();
    final words = <BillWord>[
      for (final (i, line) in [
        'Delight Distributors',
        'Invoice No: DD/901   Date: 02/11/2026',
        'Description          Qty   Unit   Rate     Amount',
        'Cashew W240 1kg      2     Kgs    780.00   1,560.00',
        'Butter 500 g         4     Box    260.00   1,040.00',
        'Maida                10    kg     30.00    300.00',
        'Total                                      2,900.00',
      ].indexed)
        for (final m in RegExp(r'\S+').allMatches(line))
          BillWord(m[0]!, left: m.start * 10, right: m.end * 10, top: i * 20, bottom: i * 20 + 14),
    ];
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
      MaterialPageRoute<void>(builder: (_) => PurchaseEditor(initial: billToDraft(store, readBill(words)))),
    );
    await settleUi();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/4_bill_read.png'));
    await teardown(tester, store);

    store = await demoDay();
    await openMore('Stock');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/5_stock.png'));
    await teardown(tester, store);

    store = await demoDay();
    await openMore('Reports');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/6_reports.png'));
    await teardown(tester, store);
  });

  // Google Play, shop set (release 1.2): a general store — no recipes, items
  // with "Buy · Sell", a GST bill with loose rice by the kg, and the setup
  // screen without an industry list.
  // flutter test --tags screenshots --run-skipped --update-goldens test/screenshots_test.dart --plain-name 'play store shop'
  testWidgets('play store shop screenshots', (tester) async {
    const play = Size(1080, 1920);
    Future<void> settleUi([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    Future<void> flush([int n = 10]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Rational ex(int incl, int gst) => roundTo(di(incl) / (one + pct(di(gst))), unitCostScale);

    Future<RiekiStore> shopDay() async {
      final store = await pumpApp(tester, sample: false, size: play, dpr: 2.5);
      final db = store.db;
      db.saveBusiness(
        BusinessesCompanion.insert(
          name: 'Shree Traders',
          type: BusinessType.reseller,
          gstScheme: GstScheme.regular,
          stateCode: '27',
          packId: 'shop',
          gstin: const Value('27AAPFU0939F1ZV'),
          switches: const Value('warranty,words=recipe'),
          modules: Value(modulesToText({Module.billing, Module.stock, Module.costing, Module.credit})),
        ),
      );
      await flush(4);
      // name, unit, cost, price incl. GST, GST %, stock (null: not kept in stock)
      final rows = <(String, String, int, int, int, int?)>[
        ('Basmati rice (loose)', 'kg', 72, 95, 5, 60),
        ('Sugar (loose)', 'kg', 40, 46, 5, 80),
        ('Notebook 172 pages', 'pcs', 42, 60, 12, 120),
        ('Ball pen, blue', 'pcs', 6, 10, 18, 300),
        ('Detergent powder 1 kg', 'pcs', 95, 120, 18, 40),
        ('Toothpaste 150 g', 'pcs', 78, 99, 18, 36),
        ('Lamination (A4)', 'pcs', 8, 20, 18, null),
      ];
      final ids = <String, int>{};
      for (final (name, unit, cost, price, gst, _) in rows) {
        db
            .saveItem(
              ItemsCompanion.insert(
                name: name,
                kind: ItemKind.purchased,
                stockUnit: unit,
                tracking: Tracking.none,
                gstRate: di(gst),
                standardCost: Value(di(cost)),
                salePrice: Value(ex(price, gst)),
                trackStock: Value(rows.firstWhere((r) => r.$1 == name).$6 != null),
                stockClass: const Value(StockClass.traded),
              ),
              const [],
            )
            .then((id) => ids[name] = id);
        await flush(2);
      }
      store.stock.postOpeningStock([
        for (final r in rows)
          if (r.$6 != null)
            OpeningLine(ids[r.$1]!)
              ..qty = di(r.$6!)
              ..unitCost = di(r.$3),
      ]);
      await flush();
      // This morning's purchase bill from the distributor.
      final pd = PurchaseDraft()
        ..billNo = 'GD/2241'
        ..date = DateTime.now();
      pd.lines.first
        ..itemId = ids['Toothpaste 150 g']
        ..qty = di(24)
        ..unit = 'pcs'
        ..rate = di(76)
        ..gstRate = di(18);
      store.stock.postPurchase(pd);
      await flush();
      SaleLineDraft line(String name, String qty, String unit) {
        final item = store.item(ids[name]!)!;
        return SaleLineDraft()
          ..itemId = item.id
          ..qty = d(qty)
          ..unit = unit
          ..price = store.salesSvc.defaultPrice(item, unit, includeTax: true)
          ..gstRate = item.gstRate;
      }

      for (final lines in [
        [line('Basmati rice (loose)', '2.5', 'kg'), line('Sugar (loose)', '2', 'kg'), line('Toothpaste 150 g', '1', 'pcs')],
        [line('Notebook 172 pages', '6', 'pcs'), line('Ball pen, blue', '10', 'pcs'), line('Lamination (A4)', '4', 'pcs')],
        [line('Detergent powder 1 kg', '2', 'pcs'), line('Basmati rice (loose)', '5', 'kg')],
      ]) {
        final sale = SaleDraft()..pricesIncludeTax = true;
        sale.lines.addAll(lines);
        sale.paid[PayMode.cash] = store.salesSvc.preview(sale).total;
        store.salesSvc.post(sale);
        await flush();
      }
      return store;
    }

    Future<void> openMore(String label) async {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.more_horiz)));
      await settleUi();
      await tester.tap(find.descendant(of: find.byType(GridView), matching: find.text(label)));
      await settleUi(12);
    }

    var store = await shopDay();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/s1_shop_home.png'));
    await openMore('Items');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/s2_shop_items.png'));
    await teardown(tester, store);

    store = await shopDay();
    await tester.tap(find.byType(NavigationDestination).at(1));
    await settleUi(8);
    for (final name in ['Basmati rice (loose)', 'Notebook 172 pages', 'Notebook 172 pages', 'Ball pen, blue', 'Lamination (A4)']) {
      await tester.tap(find.widgetWithText(ProductTile, name).first);
      await tester.pump(const Duration(milliseconds: 250));
    }
    await settleUi();
    await tester.tap(find.text('Review bill'));
    await settleUi();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/s3_shop_bill.png'));
    await teardown(tester, store);

    // Setup: how you work + what applies (no industry list).
    store = await pumpApp(tester, sample: false, size: play, dpr: 2.5);
    await tester.enterText(find.byType(TextField).first, 'Shree Traders');
    await tester.tap(find.text('I buy and sell goods'));
    await settleUi();
    await tester.tap(find.text('Continue'));
    await settleUi(8);
    await tester.tap(find.text('Warranty'));
    await settleUi();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/s0_setup.png'));
    await teardown(tester, store);

    // Rieki Cloud on (2.0): the shop phone as main, the counter PC syncing.
    store = await shopDay();
    store.db.update(store.db.thisDevice).write(const ThisDeviceCompanion(name: Value('Pixel 8')));
    await flush(3);
    final me = store.device!;
    store.db.into(store.db.pairedDevices).insert(
      PairedDevicesCompanion.insert(deviceId: me.deviceId, name: 'Pixel 8', seriesCode: '', key: 'k1', lastSync: Value(DateTime.now())),
    );
    store.db.into(store.db.pairedDevices).insert(
      PairedDevicesCompanion.insert(
        deviceId: 'counter-pc-0001',
        name: 'Counter PC',
        seriesCode: 'A',
        key: 'k2',
        lastSync: Value(DateTime.now().subtract(const Duration(seconds: 20))),
      ),
    );
    await flush();
    final ctl = SyncController(store: () => store, swapBook: (_, _) async {}, auto: false);
    ctl.cloud.state = CloudState(
      business: 'shop-demo-01',
      key: Uint8List(32),
      device: me.deviceId,
      secret: 'demo-secret-0123456789',
      lastCopy: DateTime.now().subtract(const Duration(minutes: 2)),
    );
    Navigator.of(tester.element(find.byType(NavigationBar))).push(MaterialPageRoute<void>(builder: (_) => DevicesScreen(sync: ctl)));
    await settleUi(12);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('store/s4_cloud.png'));
    ctl.dispose();
    await teardown(tester, store);
  });
}
