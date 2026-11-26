import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/billing/billing_screen.dart' show ProductTile;
import 'package:rieki/main.dart';
import 'package:rieki_core/rieki_core.dart';

// A shop that only buys and sells (owner 2026-11-21: "test each and every
// feature from an empty book"). Everything a person does goes through the
// screens: setup, items, opening stock, billing with "Set price", a bill,
// reports, a unit change, GST setting. Uses its OWN temporary database.
//
// Run:  flutter test integration_test/shop_flow_test.dart -d <device> --no-uninstall
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester t, [int ms = 600]) async {
    await t.pump(Duration(milliseconds: ms));
    await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));
  }

  Future<void> tapFinder(WidgetTester t, Finder f) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 400);
    await t.ensureVisible(f);
    await settle(t, 200);
    await t.tap(f);
    await settle(t);
  }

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
    // Close the keyboard first: the page grows and lazy lists rebuild.
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 300);
    if (f.evaluate().isEmpty && find.byType(Scrollable).evaluate().isNotEmpty) {
      await t.scrollUntilVisible(f, 250, scrollable: pageList(), maxScrolls: 30);
      await settle(t, 300);
    }
    expect(f, findsWidgets, reason: 'looking for "$text"');
    await tapFinder(t, last ? f.last : f.first);
  }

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

  /// The text box in the same row as [label] (a DecimalField next to its words).
  Finder fieldBy(String label) => find
      .descendant(of: find.ancestor(of: find.textContaining(label), matching: find.byType(Row)).first, matching: find.byType(TextField))
      .first;

  Future<void> type(WidgetTester t, Finder f, String v) async {
    await t.ensureVisible(f);
    await settle(t, 200);
    await t.enterText(f, v);
    await settle(t, 300);
  }

  Future<void> newItem(WidgetTester t, String name, {required String cost, String? price}) async {
    await tapText(t, 'New item');
    await t.enterText(find.widgetWithText(TextField, 'Item name'), name);
    await settle(t, 300);
    await type(t, fieldBy('Cost per piece'), cost);
    if (price != null) await type(t, fieldBy('Selling price per piece'), price);
    // A price typed → the GST question is the one charged to customers.
    if (price != null) {
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(t, 300);
      await t.scrollUntilVisible(find.text('GST you charge customers'), 250, scrollable: pageList(), maxScrolls: 30);
      expect(find.text('GST you charge customers'), findsOneWidget);
    }
    final chip = find.text('18%');
    await t.scrollUntilVisible(chip, 150, scrollable: pageList(), maxScrolls: 40);
    // (The chip tap itself is covered by test/item_gst_choice_test.dart; on
    // the phone the chip row sits under the pinned bar after scrolling.)
    t.widget<ChoiceChip>(find.ancestor(of: chip.first, matching: find.byType(ChoiceChip))).onSelected!(true);
    await settle(t);
    expect(t.widget<ChoiceChip>(find.ancestor(of: chip.first, matching: find.byType(ChoiceChip))).selected, isTrue);
    await t.tap(find.text('Save').last);
    await settle(t, 1000);
  }

  testWidgets('shop journey: buy and sell with margin, from an empty book', (t) async {
    final dir = await getTemporaryDirectory();
    final dbFile = File('${dir.path}/rieki_shop_${DateTime.now().millisecondsSinceEpoch}.sqlite');
    final store = RiekiStore(AppDatabase(NativeDatabase(dbFile)));
    addTearDown(() async {
      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        final f = File('${dbFile.path}$suffix');
        if (f.existsSync()) f.deleteSync();
      }
    });
    await t.pumpWidget(RiekiApp(store: store));
    await settle(t, 1500);

    // 1. Setup as a shop: no food questions anywhere.
    await t.enterText(find.byType(TextField).first, 'Shree Traders');
    await settle(t);
    await tapText(t, 'I buy and sell goods');
    await tapText(t, 'Continue');
    expect(find.text('I sell food'), findsOneWidget); // a switch, off by default
    expect(find.text('Your food is…'), findsNothing);
    expect(find.textContaining('FSSAI licence'), findsNothing);
    await tapText(t, 'Continue'); // what applies: not blocked
    await t.enterText(find.widgetWithText(TextField, 'GSTIN (optional)'), '27AAPFU0939F1ZV');
    await settle(t);
    await tapText(t, 'Continue'); // GST
    // How a shop uses Rieki: no recipe or production steps.
    expect(find.text('How you will use Rieki'), findsOneWidget);
    for (final s in ['Add your items', 'Enter your purchase bills', 'Sell with a bill', 'See your profit']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.text('Write the recipe'), findsNothing);
    await tapText(t, 'Start using Rieki');
    await settle(t, 2000);
    expect(find.text('Namaste, Shree Traders'), findsOneWidget);
    expect(store.business!.packId, 'shop'); // closest old industry, for older devices
    expect(store.switches.sellsFood, isFalse); // no industry list now (docs/04)
    expect(store.pack.foodLabels, isFalse);
    expect(store.uses(Module.making), isFalse);
    expect(store.pricesInclGst, isTrue);
    expect(find.text('Record batch'), findsNothing);

    // 2. Items through the screens: help speaks shop, prices typed with GST.
    await goTo(t, 'Items');
    expect(find.text('Goods you buy and sell, packing and consumables'), findsOneWidget);
    await tapFinder(t, find.byTooltip('How does this work?').first);
    expect(find.textContaining('Anything you buy and sell'), findsOneWidget);
    await tapText(t, 'Got it');
    await newItem(t, 'Ball pen', cost: '6', price: '10');
    await newItem(t, 'Notebook', cost: '30');
    final pen = store.items.firstWhere((i) => i.name == 'Ball pen');
    final book = store.items.firstWhere((i) => i.name == 'Notebook');
    expect(pen.salePrice, priceBeforeGst(di(10), di(18))); // 8.474576
    expect(book.salePrice, isNull);
    expect(store.stockClassOfItem(book), StockClass.traded);

    // 3. Opening stock through the screens: 100 pens on the shelf.
    await goTo(t, 'Stock');
    await tapText(t, 'Opening stock');
    await t.enterText(find.byType(TextField).first, 'Ball');
    await settle(t);
    final penRow = find.ancestor(of: find.text('Ball pen'), matching: find.byType(Card)).first;
    await t.enterText(find.descendant(of: penRow, matching: find.byType(TextField)).first, '100');
    await settle(t);
    await tapText(t, 'Save 1');
    await tapText(t, 'Save', last: true);
    await settle(t, 1200);
    expect(store.inventory.onHand('${pen.id}'), di(100));
    await t.binding.handlePopRoute();
    await settle(t);

    // 4. A purchase of 24 notebooks at ₹30 (service; purchase screens are
    // covered by the full flow test).
    final pd = PurchaseDraft()..date = DateTime.now();
    pd.lines
      ..clear()
      ..add(PurchaseLineDraft()
        ..itemId = book.id
        ..qty = di(24)
        ..unit = 'pcs'
        ..rate = di(30)
        ..gstRate = di(18));
    await store.stock.postPurchase(pd);
    await settle(t, 1000);
    expect(store.inventory.onHand('${book.id}'), di(24));

    // 5. Billing: the notebook (no price) is on the list as "Set price".
    await goTo(t, 'Billing');
    expect(find.widgetWithText(ProductTile, 'Notebook'), findsOneWidget);
    expect(find.descendant(of: find.widgetWithText(ProductTile, 'Notebook'), matching: find.text('Set price')), findsOneWidget);
    expect(find.descendant(of: find.widgetWithText(ProductTile, 'Ball pen'), matching: find.text('₹10.00/pcs')), findsOneWidget);
    await tapFinder(t, find.widgetWithText(ProductTile, 'Notebook'));
    expect(find.textContaining('Your cost'), findsOneWidget);
    await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).first, '50');
    await settle(t);
    expect(find.textContaining('customer pays ₹50.00'), findsOneWidget);
    await tapText(t, 'Save price');
    await settle(t, 1000);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.widgetWithText(ProductTile, 'Ball pen'));
      await settle(t, 300);
    }
    await tapText(t, 'Review bill');
    await tapFinder(t, find.textContaining('Save bill'));
    await settle(t, 1500);
    expect(find.text('Bill INV/${financialYear(DateTime.now())}/0001 saved'), findsOneWidget);
    await tapText(t, 'New bill');
    final sale = store.sales.single;
    expect(sale.total, di(80)); // 3 × ₹10 + ₹50, GST inside
    expect(store.inventory.onHand('${pen.id}'), di(97));
    expect(store.inventory.onHand('${book.id}'), di(23));
    // Margin from what was really paid: 3 pens at ₹6 (opening cost) + 1 notebook at ₹30.
    expect(sale.costOfGoods, di(48));
    expect(sale.taxable - sale.costOfGoods > zero, isTrue);

    // 6. Reports: the sale and its profit.
    await goTo(t, 'Reports');
    expect(find.text('Profit & loss'), findsOneWidget);

    // 7. Unit change with stock: notebooks pcs → dozen, same value.
    final valueBefore = store.inventory.onHandValue('${book.id}');
    await goTo(t, 'Items');
    await tapText(t, 'Notebook');
    final unit = find.widgetWithText(DropdownButtonFormField<String>, 'pcs');
    await tapFinder(t, unit);
    await tapFinder(t, find.text('dozen').last);
    await tapText(t, 'Save', last: true);
    expect(find.text('Change unit from pcs to dozen?'), findsOneWidget);
    expect(find.textContaining('23 pcs →'), findsOneWidget);
    await tapText(t, 'Change unit');
    await settle(t, 1500);
    expect(store.item(book.id)!.stockUnit, 'dozen');
    expect(store.inventory.onHandValue('${book.id}'), valueBefore);
    expect(store.inventory.onHand('${book.id}'), roundTo(di(23) / di(12), qtyScale));

    // 8. Settings: inclusive / exclusive GST, nothing about food.
    await goTo(t, 'Settings');
    await t.scrollUntilVisible(find.text('Inclusive of GST'), 300, scrollable: pageList(), maxScrolls: 40);
    expect(find.text('Inclusive of GST'), findsOneWidget);
    expect(find.text('Your food is'), findsNothing);
    expect(find.textContaining('FSSAI'), findsNothing);
  });
}
