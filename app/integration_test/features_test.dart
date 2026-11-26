// New features on a real device (phone or Linux desktop): food setup, FSSAI,
// bill discount + receipts, stock report, day-wise summary, packing labels,
// printing settings, camera scanner (phones). Uses its OWN temporary
// database — the owner's real data is never touched.
//
// Run:  flutter test integration_test/features_test.dart -d <device> --no-uninstall
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/production_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/billing/invoice_pdf.dart';
import 'package:rieki/features/billing/sales_list.dart';
import 'package:rieki/features/items/item_editor.dart';
import 'package:rieki/features/labels/label_pdf.dart';
import 'package:rieki/features/production/production_screen.dart';
import 'package:rieki/features/reports/day_summary_screen.dart';
import 'package:rieki/features/reports/stock_report_screen.dart';
import 'package:rieki/main.dart';
import 'package:rieki/widgets/barcode_scan.dart';
import 'package:rieki_core/rieki_core.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester t, [int ms = 600]) async {
    await t.pump(Duration(milliseconds: ms));
    await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));
  }

  Future<void> tapFinder(WidgetTester t, Finder f) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 300);
    await t.ensureVisible(f);
    await settle(t, 200);
    await t.tap(f);
    await settle(t);
  }

  Future<void> tapText(WidgetTester t, String text) async {
    final f = find.text(text);
    if (f.evaluate().isEmpty) {
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(t, 300);
      await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).last, maxScrolls: 40);
      await settle(t, 300);
    }
    expect(f, findsWidgets, reason: 'looking for "$text"');
    await tapFinder(t, f.first);
  }

  Future<void> open(WidgetTester t, Widget screen) async {
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => screen));
    await settle(t, 1000);
  }

  Future<void> back(WidgetTester t) async {
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await settle(t, 600);
  }

  testWidgets('food setup → discount bill → receipts → reports → labels', (t) async {
    final dir = await getTemporaryDirectory();
    final dbFile = File('${dir.path}/rieki_features_${DateTime.now().millisecondsSinceEpoch}.sqlite');
    final store = RiekiStore(AppDatabase(NativeDatabase(dbFile)));
    addTearDown(() async {
      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        final f = File('${dbFile.path}$suffix');
        if (f.existsSync()) f.deleteSync();
      }
    });
    await t.pumpWidget(RiekiApp(store: store));
    await settle(t, 1500);

    // 1. Setup: food → pure veg, both packed & loose, FSSAI number
    await t.enterText(find.byType(TextField).first, 'Feature Sweets');
    await settle(t);
    await tapText(t, 'Continue');
    expect(find.text('Electronics assembly'), findsNothing); // no industry list (docs/04)
    await tapText(t, 'I sell food');
    await tapText(t, 'Pure veg');
    await tapText(t, 'Both');
    await t.enterText(find.widgetWithText(TextField, 'FSSAI licence / registration no.'), '11521999000123');
    await settle(t);
    await tapText(t, 'Continue'); // what applies
    await t.enterText(find.widgetWithText(TextField, 'GSTIN (optional)'), '27AAPFU0939F1ZV'); // sets the state
    await settle(t);
    await tapText(t, 'Continue');
    await tapText(t, 'Explore with a sample bakery first');
    await tapText(t, 'Start using Rieki');
    await settle(t, 2500);
    final b = store.business!;
    expect(b.diet, Diet.veg);
    expect(b.soldAs, SoldAs.both);
    expect(b.fssaiNo, '11521999000123');
    await store.db.update(store.db.businesses).write(const BusinessesCompanion(address: Value('Shop 4, Market Road, Pune')));

    // 2. Make a product: Kaju Katli 250 g packs, recipe, batch
    Future<int> item(String n) => store.db.saveItem(
      ItemsCompanion.insert(name: n, kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: zero),
      const [],
    );
    final kaju = await item('Kaju');
    final sugar = await item('Sugar for katli');
    final katli = await store.db.saveItem(
      ItemsCompanion.insert(
        name: 'Kaju Katli',
        kind: ItemKind.manufactured,
        stockUnit: 'kg',
        tracking: Tracking.batch,
        gstRate: d('5'),
        salePrice: Value(d('960')),
        expiryTracked: const Value(true),
        shelfLifeDays: const Value(15),
        packQty: Value(d('250')),
        packUnit: const Value('g'),
        gtin: const Value('2000000000053'),
      ),
      const [],
    );
    final f = await store.db.createFormula(katli, one, 'kg');
    await store.db.addFormulaLine(f, kaju, d('700'), 'g');
    await store.db.addFormulaLine(f, sugar, d('300'), 'g');
    await settle(t, 800);
    final pd = PurchaseDraft()..date = DateTime.now();
    pd.lines
      ..clear()
      ..addAll([
        for (final (id, r) in [(kaju, '900'), (sugar, '45')])
          PurchaseLineDraft()
            ..itemId = id
            ..qty = di(5)
            ..unit = 'kg'
            ..rate = d(r)
            ..gstRate = zero,
      ]);
    await store.stock.postPurchase(pd);
    await store.production.post(RunDraft(f)..batches = di(2));
    await settle(t, 1000);
    expect(store.inventory.onHand('$katli'), di(2));

    // 3. Item editor: label section shows recipe allergens + MRP from price
    await open(t, ItemEditor(item: store.item(katli)));
    // The page's own list (text fields have scroll areas of their own).
    await t.scrollUntilVisible(find.text('More options'), 250, scrollable: find.byType(Scrollable).first, maxScrolls: 40);
    await tapText(t, 'More options');
    await t.scrollUntilVisible(find.text('Packing label'), 250, scrollable: find.byType(Scrollable).first, maxScrolls: 40);
    await settle(t);
    expect(find.text('Veg (your business is pure veg)'), findsOneWidget);
    expect(find.textContaining('₹252.00 from your selling price'), findsOneWidget);
    expect(find.text('Found from the recipe — tap to change.'), findsOneWidget);
    await back(t);

    // 4. Batch → label icon → label screen complete; PDFs build on device
    final run = store.runs.single;
    await open(t, RunDetail(runId: run.id));
    await tapFinder(t, find.byTooltip('Print packing labels'));
    expect(find.text('Packing labels'), findsOneWidget);
    expect(find.text('✓ All FSSAI label details are filled in.'), findsOneWidget);
    final label = store.labels.labelFor(store.item(katli)!, batchNo: 'B1', madeOn: DateTime.now());
    expect(label.ingredients, 'Kaju, Sugar for katli');
    expect(label.allergens, ['Tree nuts']);
    for (final s in LabelSize.values) {
      expect((await buildLabelsPdf(label, s, 3)).length, greaterThan(1000), reason: s.name);
    }
    await back(t);
    await back(t);

    // 5. A bill with 10% discount; receipt PDFs in all three sizes
    final sd = SaleDraft()
      ..pricesIncludeTax = true
      ..discount = di(10)
      ..discountPercent = true;
    sd.lines.add(
      SaleLineDraft()
        ..itemId = katli
        ..qty = one
        ..unit = 'kg'
        ..price = d('1008')
        ..gstRate = d('5'),
    );
    sd.paid[PayMode.cash] = store.salesSvc.preview(sd).total;
    final saleId = await store.salesSvc.post(sd);
    await settle(t, 800);
    expect(store.sales.single.total, d('907')); // 1008 − 100.80 = 907.20 → 907
    for (final p in BillPaper.values) {
      expect((await billPdf(store, saleId, paper: p)).length, greaterThan(1000), reason: p.name);
    }
    await open(t, SaleDetail(saleId: saleId));
    expect(find.text('Discount given'), findsOneWidget);
    await back(t);

    // 6. Reports: stock report + day-wise summary open with today's numbers
    await open(t, const StockReportScreen());
    expect(find.text('Kaju Katli'), findsOneWidget);
    await tapText(t, 'Leakage');
    await tapText(t, 'All movements');
    expect(find.textContaining('Kaju Katli · Sold'), findsOneWidget);
    await back(t);
    await open(t, const DaySummaryScreen());
    expect(find.textContaining('1 bill · ₹907.00'), findsOneWidget);
    await back(t);

    // 7. Phone only: the camera scanner opens and closes
    if (canScanWithCamera) {
      await open(t, BarcodeScanPage(title: 'Scan to bill', onCode: (_) => const ScanResult(true, 'ok')));
      expect(find.text('Scan to bill'), findsOneWidget);
      await settle(t, 1500);
      await tapText(t, 'Done');
    }

    await t.pumpWidget(const SizedBox());
    store.dispose();
    await settle(t, 300);
  });
}
