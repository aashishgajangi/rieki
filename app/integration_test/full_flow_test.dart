import 'package:rieki/features/billing/billing_screen.dart' show ProductTile;
import 'package:rieki/features/purchase/purchase_screen.dart' show PurchaseEditor;
import 'package:drift/drift.dart' show Value;
import 'dart:async';
// End-to-end test on a real device. Uses its OWN temporary database — the
// owner's real data is never touched.
//
// Run:  flutter test integration_test/full_flow_test.dart -d <device> --no-uninstall
// (--no-uninstall is REQUIRED: the default uninstalls the app = data loss.)
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rieki/features/stock/stock_count_screen.dart';
import 'package:rieki/data/backup_service.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/production_service.dart';
import 'package:rieki/data/reports_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/export/accounts_export.dart';
import 'package:rieki/export/tally_export.dart';
import 'package:rieki/export/xlsx.dart';
import 'package:rieki/features/billing/invoice_pdf.dart';
import 'package:rieki/features/reports/export_screen.dart';
import 'package:rieki/main.dart';
import 'package:rieki_core/rieki_core.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late RiekiStore store;
  late File dbFile;

  Future<void> settle(WidgetTester t, [int ms = 600]) async {
    await t.pump(Duration(milliseconds: ms));
    await t.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
  }

  /// Like a person: close the keyboard, scroll the target into view, tap.
  Future<void> tapFinder(WidgetTester t, Finder f) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 400);
    await t.ensureVisible(f);
    await settle(t, 200);
    await t.tap(f);
    await settle(t);
  }

  /// The page's main vertical list (not a text box's own scroll area, which
  /// can scroll out of view on smaller phones).
  Finder pageList() => find.byElementPredicate((e) {
    final w = e.widget;
    if (w is! Scrollable || w.axisDirection != AxisDirection.down) return false;
    var inTextField = false;
    e.visitAncestorElements((a) {
      if (a.widget is EditableText) inTextField = true;
      return !inTextField;
    });
    return !inTextField;
  }).last;

  Future<void> tapText(WidgetTester t, String text, {bool last = false}) async {
    final f = find.text(text);
    if (f.evaluate().isEmpty && find.byType(Scrollable).evaluate().isNotEmpty) {
      // Off-screen in a lazy list: scroll down like a person until it appears.
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(t, 300);
      await t.scrollUntilVisible(f, 250, scrollable: pageList(), maxScrolls: 30);
      await settle(t, 300);
    }
    expect(f, findsWidgets, reason: 'looking for "$text"');
    await tapFinder(t, last ? f.last : f.first);
  }

  /// Bottom bar on phones: first four tabs + More grid.
  Future<void> goTo(WidgetTester t, String label) async {
    final inBar = find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
    if (inBar.evaluate().isNotEmpty) {
      await t.tap(inBar.first);
      await settle(t);
      return;
    }
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.more_horiz)));
    await settle(t);
    await t.tap(find.descendant(of: find.byType(GridView), matching: find.text(label)));
    await settle(t);
  }

  testWidgets('full owner journey on the phone', (t) async {
    final dir = await getTemporaryDirectory();
    dbFile = File('${dir.path}/rieki_e2e_${DateTime.now().millisecondsSinceEpoch}.sqlite');
    store = RiekiStore(AppDatabase(NativeDatabase(dbFile)));
    // Always remove the test database, even if a step fails.
    addTearDown(() async {
      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        final f = File('${dbFile.path}$suffix');
        if (f.existsSync()) f.deleteSync();
      }
    });
    await t.pumpWidget(RiekiApp(store: store));
    await settle(t, 1500);

    // 1. Setup wizard
    expect(find.text('Welcome to Rieki'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'E2E Bakery');
    await settle(t);
    await tapText(t, 'Continue');
    await tapText(t, 'Pure veg'); // food: veg / non-veg is asked
    await tapText(t, 'Continue'); // industry
    await tapText(t, 'Continue'); // what you need
    await t.enterText(find.widgetWithText(TextField, 'GSTIN (optional)'), '27AAPFU0939F1ZV'); // sets the state
    await settle(t);
    await tapText(t, 'Continue'); // GST
    expect(find.text('Make a batch'), findsOneWidget); // How you will use Rieki (maker)
    expect(find.text('Start empty (recommended)'), findsOneWidget);
    await tapText(t, 'Explore with a sample bakery first');
    await tapText(t, 'Start using Rieki');
    await settle(t, 2000);
    expect(find.text('Namaste, E2E Bakery'), findsOneWidget);
    expect(find.text('Getting started'), findsOneWidget);
    expect(find.text('2 of 7 done'), findsOneWidget);

    // 2. Help sheet opens and closes
    await tapFinder(t, find.byTooltip('How does this work?').first);
    expect(find.text('Got it'), findsOneWidget);
    await tapText(t, 'Got it');

    // 3. Back button: section → Home → "press again"
    await tapText(t, 'Money received');
    expect(find.text('Getting started'), findsNothing);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.text('Getting started'), findsOneWidget);

    // 3b. Opening stock through the screens: 5 kg sugar already on the shelf
    await goTo(t, 'Stock');
    await tapText(t, 'Opening stock');
    await t.enterText(find.byType(TextField).first, 'Sugar'); // search, like a person would
    await settle(t);
    final sugarRow = find.ancestor(of: find.text('Sugar'), matching: find.byType(Card)).first;
    await t.enterText(find.descendant(of: sugarRow, matching: find.byType(TextField)).first, '5');
    await settle(t);
    await tapText(t, 'Save 1');
    await tapText(t, 'Save', last: true);
    await settle(t, 1200);
    expect(store.inventory.onHand('${store.items.firstWhere((i) => i.name == 'Sugar').id}'), di(5));
    await t.binding.handlePopRoute(); // Stock → Home
    await settle(t);

    // 4. Stock in via a purchase (service — UI entry is covered by other tests)
    final ids = {for (final i in store.items) i.name: i.id};
    final pd = PurchaseDraft()..date = DateTime.now();
    pd.lines.clear();
    for (final (n, q, r) in [
      ('Maida', '50', '30'),
      ('Sugar', '10', '42'),
      ('Yeast', '1', '200'),
      ('Salt', '5', '20'),
      ('Refined oil', '5', '150'),
      ('Water', '50', '0'),
      ('Bread pouch', '200', '1.5'),
    ]) {
      pd.lines.add(
        PurchaseLineDraft()
          ..itemId = ids[n]
          ..qty = d(q)
          ..unit = store.item(ids[n]!)!.stockUnit
          ..rate = d(r)
          ..gstRate = di(5)
          ..expiry = DateTime.now().add(const Duration(days: 90)),
      );
    }
    await store.stock.postPurchase(pd);
    await settle(t, 1000);

    // 5. Production: 1 batch of bread (dough made on the fly)
    final breadF = store.formulaForItem(ids['Bread loaf 400 g']!)!;
    await store.production.post(RunDraft(breadF.id));
    await settle(t, 1000);
    expect(store.inventory.onHand('${ids['Bread loaf 400 g']}'), di(40));

    // 6. Production screen shows the batch
    await goTo(t, 'Production');
    expect(find.textContaining('Bread loaf 400 g ·'), findsWidgets);

    // 7. Billing: tap bread (no price yet) → set-price dialog → 30% margin → save
    await goTo(t, 'Billing');
    await tapFinder(t, find.widgetWithText(ProductTile, 'Bread loaf 400 g').first);
    expect(find.textContaining('Your cost'), findsOneWidget);
    await tapFinder(t, find.textContaining('% margin').at(1)); // the 30% chip
    await tapText(t, 'Save price');
    await settle(t, 1000);
    // product added after pricing; add 2 more
    for (var i = 0; i < 2; i++) {
      await t.tap(find.widgetWithText(ProductTile, 'Bread loaf 400 g').first);
      await settle(t, 300);
    }
    await tapText(t, 'Review bill');
    await tapFinder(t, find.textContaining('Save bill'));
    await settle(t, 1500);
    expect(find.text('Bill INV/${financialYear(DateTime.now())}/0001 saved'), findsOneWidget);
    await tapText(t, 'New bill');
    expect(store.sales.single.total > zero, isTrue);
    expect(store.inventory.onHand('${ids['Bread loaf 400 g']}'), di(37));

    // 7a. Edit the bill through the screens: 3 → 4 loaves, same number
    await tapText(t, 'Bills');
    await tapFinder(t, find.textContaining('INV/${financialYear(DateTime.now())}/0001').first);
    final before = store.sales.single.total;
    await tapFinder(t, find.byTooltip('Edit bill'));
    expect(find.textContaining('Edit bill INV/'), findsOneWidget);
    await tapFinder(t, find.byIcon(Icons.add).first);
    await tapFinder(t, find.textContaining('Save changes ₹'));
    expect(find.textContaining('Save changes to INV/'), findsOneWidget);
    await tapText(t, 'Save changes', last: true);
    await settle(t, 1500);
    expect(store.sales.length, 1);
    expect(store.saleLines.single.qty, di(4));
    expect(store.sales.single.total > before, isTrue);
    expect(store.inventory.onHand('${ids['Bread loaf 400 g']}'), di(36));
    expect(store.revisions.single.oldTotal, before);
    expect(find.text('Edited once'), findsOneWidget); // back on the bill, history shown

    // 7b. Return 1 loaf through the screens → credit note
    await tapFinder(t, find.byTooltip('Return items'));
    expect(find.textContaining('can return 4'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '1');
    await settle(t);
    await tapText(t, 'Customer changed mind');
    await tapText(t, 'Save return');
    await settle(t, 1500);
    expect(find.textContaining('Credit note CN/${financialYear(DateTime.now())}/0001 saved'), findsOneWidget);
    await tapText(t, 'Done');
    await settle(t, 800);
    expect(store.creditNotes.single.refundMode, PayMode.cash);
    expect(store.inventory.onHand('${ids['Bread loaf 400 g']}'), di(37)); // back in stock
    // close bill detail + bills list
    await t.binding.handlePopRoute();
    await settle(t);
    await t.binding.handlePopRoute();
    await settle(t);

    // 7c. Return 1 bag-worth of pouches to the supplier through the screens → debit note
    await goTo(t, 'Purchase');
    await tapFinder(t, find.textContaining('Cash purchase').first);
    await tapFinder(t, find.byTooltip('Return to supplier'));
    await t.scrollUntilVisible(find.text('Bread pouch'), 200, scrollable: pageList());
    await settle(t);
    final pouchCard = find.ancestor(of: find.text('Bread pouch'), matching: find.byType(Card)).first;
    await t.enterText(find.descendant(of: pouchCard, matching: find.byType(TextField)).first, '10');
    await settle(t);
    await tapText(t, 'Damaged');
    await tapText(t, 'Save return');
    await settle(t, 1500);
    expect(find.textContaining('Debit note DN/${financialYear(DateTime.now())}/0001 saved'), findsOneWidget);
    await tapText(t, 'Done');
    await settle(t, 800);
    expect(store.debitNotes.single.stockValue > zero, isTrue);
    await t.binding.handlePopRoute(); // close bill detail
    await settle(t);

    // 7d. Supplier credit: a bill on credit, then pay part through the screens
    final mill = store.suppliers.first;
    final credit = PurchaseDraft()
      ..supplierId = mill.id
      ..date = DateTime.now()
      ..paid = {};
    credit.lines
      ..clear()
      ..add(
        PurchaseLineDraft()
          ..itemId = ids['Sugar']
          ..qty = di(10)
          ..unit = 'kg'
          ..rate = di(40)
          ..gstRate = di(5)
          ..expiry = DateTime.now().add(const Duration(days: 90)),
      );
    final creditId = await store.stock.postPurchase(credit); // ₹420 owed
    await settle(t, 800);
    expect(store.payables.outstanding(mill.id), di(420));
    // Edit it through the screens (nothing used yet): opens filled in, saves.
    await goTo(t, 'Purchase');
    await tapFinder(t, find.textContaining(mill.name).first);
    await tapFinder(t, find.byTooltip('Edit bill'));
    expect(find.text('Edit purchase bill'), findsOneWidget);
    await tapText(t, 'Save changes');
    await tapText(t, 'Save changes', last: true);
    await settle(t, 1500);
    expect(store.revisionsOf('purchase', creditId).length, 1);
    expect(store.payables.outstanding(mill.id), di(420)); // still on credit
    await t.binding.handlePopRoute(); // close bill detail
    await settle(t);
    await goTo(t, 'Suppliers');
    await tapFinder(t, find.text(mill.name).first);
    await tapText(t, 'Pay supplier');
    await t.enterText(find.byType(TextField).first, '120');
    await settle(t);
    await tapText(t, 'Save payment');
    await settle(t, 800);
    expect(store.payables.outstanding(mill.id), di(300));
    await t.binding.handlePopRoute(); // close ledger
    await settle(t);

    // 8. Invoice PDF builds on the device (₹ font, amount in words)
    final pdf = await buildInvoicePdf(store, store.sales.single.id);
    expect(pdf.length, greaterThan(1000));

    // 9. Settings: add a sales channel with commission
    await goTo(t, 'Settings');
    await tapText(t, 'Add channel');
    await t.enterText(find.widgetWithText(TextField, 'Name'), 'Website');
    await settle(t);
    await tapText(t, 'Save', last: true);
    await settle(t, 800);
    expect(store.channels.any((c) => c.name == 'Website'), isTrue);

    // 10. Expenses: add rent
    await goTo(t, 'Expenses');
    await tapText(t, 'Add');
    await tapText(t, 'Rent');
    await t.enterText(find.byType(TextField).first, '6000');
    await settle(t);
    await tapText(t, 'Save', last: true);
    await settle(t, 800);
    expect(store.expenses.single.amount, di(6000));

    // 11. Reports show the sale and the rent
    await goTo(t, 'Reports');
    expect(find.text('Profit & loss'), findsOneWidget);
    expect(find.text('Rent'), findsWidgets);
    expect(find.text('Net loss').evaluate().isNotEmpty || find.text('Net profit').evaluate().isNotEmpty, isTrue);

    // 11a. Export for accountant: screen opens with this month's numbers; both
    // files build on the device (sharing itself is the phone's own sheet).
    await tapText(t, 'Export for accountant');
    await settle(t, 600);
    await tapFinder(t, find.descendant(of: find.byType(ExportScreen), matching: find.byType(ChoiceChip)).first);
    await settle(t);
    expect(find.textContaining('1 invoice'), findsOneWidget);
    final pres = Period.exportPresets(DateTime.now()).first;
    final ex = AccountsExport(store, pres);
    final xlsx = buildXlsx(ex.sheets());
    expect(String.fromCharCodes(xlsx.sublist(0, 2)), 'PK');
    final summaryPdf = await buildSummaryPdf(ex);
    expect(String.fromCharCodes(summaryPdf.sublist(0, 4)), '%PDF');
    expect(ex.outward.taxable, store.reports.pnl(pres).sales);
    final tally = TallyExport(store, pres);
    expect(tally.vouchers(), isNotEmpty);
    expect(tally.vouchers().every((v) => v.balanced), isTrue);
    expect(tally.vouchersXml(), contains('<VOUCHERTYPENAME>Sales</VOUCHERTYPENAME>'));
    await tapFinder(t, find.byTooltip('Ledger names for Tally'));
    await settle(t);
    expect(find.text('Ledger names for Tally'), findsOneWidget);
    await tapText(t, 'Cancel');
    await settle(t);
    await t.binding.handlePopRoute(); // back to Reports
    await settle(t);
    expect(find.text('Profit & loss'), findsOneWidget);

    // 11b. Backup snapshot on the device's own SQLite (test DB only)
    final bk = await BackupService(store.db).snapshotTo(File('${dbFile.path}.backup'));
    final info = BackupService.inspect(bk, currentSchema: store.db.schemaVersion);
    expect(info.business, 'E2E Bakery');
    expect(info.sales, 1);
    bk.deleteSync();

    // 12. Stock screen and Back to Home
    await goTo(t, 'Stock');
    expect(find.text('Stock'), findsWidgets);

    // 12a. Stock count (audit) by class through the screens (R22): Sugar is
    // counted 1 kg short; the stock follows.
    final sugarItem = store.items.firstWhere((i) => i.name == 'Sugar');
    final sugarClass = stockClassLabel[store.stockClassOfItem(sugarItem)]!;
    final sugarBook = store.inventory.onHand('${sugarItem.id}');
    expect(find.textContaining('$sugarClass · '), findsOneWidget); // class chip with its value
    await tapText(t, 'Stock count');
    await tapText(t, sugarClass);
    final countRow = find.ancestor(of: find.text('Sugar'), matching: find.byType(Card)).first;
    await t.enterText(find.descendant(of: countRow, matching: find.byType(TextField)).first, qtyText(sugarBook - one, maxScale: 6));
    await settle(t);
    expect(find.textContaining('Short 1 kg'), findsOneWidget);
    // The count screen's own Save (other kept-alive screens have one too).
    await tapFinder(t, find.descendant(of: find.byType(StockCountScreen), matching: find.text('Save')));
    await settle(t);
    await tapText(t, 'Save count');
    await settle(t, 1500);
    expect(store.inventory.onHand('${sugarItem.id}'), sugarBook - one);
    expect(store.movements.last.note, startsWith('Stock count'));

    // 12b. A bill for an item that tracks expiry but has no date (most bills
    // don't print one): a reminder before posting, not a stop.
    final cocoaId = await t.runAsync(() => store.db.saveItem(
          ItemsCompanion.insert(
            name: 'Cocoa test',
            kind: ItemKind.purchased,
            stockUnit: 'kg',
            tracking: Tracking.batch,
            gstRate: di(5),
            expiryTracked: const Value(true),
          ),
          const [],
        ));
    await settle(t, 800);
    final billsBefore = store.purchaseBills.length;
    final expDraft = PurchaseDraft()..billNo = 'EXP-0';
    expDraft.lines
      ..clear()
      ..add(PurchaseLineDraft()
        ..itemId = cocoaId
        ..qty = di(2)
        ..unit = 'kg'
        ..rate = di(400)
        ..gstRate = di(5));
    unawaited(Navigator.of(t.element(find.byType(Scaffold).first)).push(
      MaterialPageRoute<void>(builder: (_) => PurchaseEditor(initial: expDraft)),
    ));
    await settle(t, 800);
    await tapFinder(t, find.descendant(of: find.byType(PurchaseEditor), matching: find.text('Post bill')).first);
    await settle(t);
    expect(find.textContaining('No expiry date for Cocoa test'), findsOneWidget);
    await tapText(t, 'Post bill', last: true);
    await settle(t, 1500);
    expect(store.purchaseBills.length, billsBefore + 1);
    expect(store.inventory.onHand('$cocoaId'), di(2));
    await t.binding.handlePopRoute(); // Back from any section → Home
    await settle(t);
    expect(find.textContaining('Namaste'), findsOneWidget);
    await t.binding.handlePopRoute(); // on Home → asks to press again
    await settle(t, 300);
    expect(find.text('Press back again to exit'), findsOneWidget);

    // Clean up the test database (owner data untouched).
    await t.pumpWidget(const SizedBox());
    store.dispose();
    await store.db.close();
    if (dbFile.existsSync()) dbFile.deleteSync();
  });
}
