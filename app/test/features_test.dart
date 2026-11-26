import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/settings/features_screen.dart';
import 'package:rieki/shell.dart';
import 'package:rieki_core/rieki_core.dart';

// Master plan §4.3: modules. Older books keep everything; switching a module
// off hides its screens (nothing deleted); what it needs comes along.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('hide Making: Production and Recipes leave the menu; switch on again: back', (tester) async {
    tester.view.physicalSize = const Size(1200, 900); // wide: every section in the rail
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

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: AppShell())));
    await flush();
    // An older book (modules never chosen) keeps everything.
    expect(store.business!.modules, isNull);
    expect(store.modules, Module.values.toSet());
    expect(find.text('Production'), findsWidgets);
    expect(find.text('Recipes'), findsWidgets);

    FeaturesScreen.save(store, switchOff(store.modules, Module.making));
    await flush();
    expect(find.text('Production'), findsNothing);
    expect(find.text('Recipes'), findsNothing);
    expect(find.text('Billing'), findsWidgets);

    // Hiding Stock also hides what needs it.
    expect(alsoOff(Module.values.toSet(), Module.stock), {Module.making});

    FeaturesScreen.save(store, switchOn(store.modules, Module.making));
    await flush();
    expect(find.text('Production'), findsWidgets);

    // Open Expenses (below the recipe section), then hide Making: the menu
    // shrinks but the open section stays Expenses (it was chosen by name).
    await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Expenses')));
    await flush();
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.destinations[rail.selectedIndex!].label, isA<Text>().having((t) => t.data, 'label', 'Expenses'));
    FeaturesScreen.save(store, switchOff(store.modules, Module.making));
    await flush();
    final after = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(after.destinations[after.selectedIndex!].label, isA<Text>().having((t) => t.data, 'label', 'Expenses'));
    FeaturesScreen.save(store, switchOn(store.modules, Module.making));
    await flush();

    // The Features screen: hiding Credit asks first, then hides it.
    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: FeaturesScreen())));
    await flush();
    await tester.tap(find.widgetWithText(SwitchListTile, 'Credit'));
    await tester.pump();
    expect(find.text('Hide Credit?'), findsOneWidget);
    await tester.tap(find.text('Hide'));
    await flush();
    expect(store.uses(Module.credit), isFalse);
    expect(store.uses(Module.billing), isTrue);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });

  testWidgets('Features: business switches and words, saved with the closest old industry', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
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

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: FeaturesScreen())));
    await flush();
    // An old food book: its switches come from its industry, nothing saved yet.
    expect(store.business!.switches, isNull);
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'I sell food')).value, isTrue);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Recipe and batch')).selected, isTrue);

    // A soap maker: no food rules, calls them formulas.
    await tester.tap(find.text('I sell food'));
    await flush();
    await tester.tap(find.text('Formula and batch'));
    await flush();
    expect(store.business!.switches, 'expiry,words=formula');
    expect(store.business!.packId, 'food'); // closest old industry for a maker
    expect(store.pack.foodLabels, isFalse);
    expect(store.pack.labelRules.licence, '');
    expect(store.pack.formulaTerm, 'Formula');
    expect(store.pack.inputTerm, 'materials');

    // Serial numbers: older devices see the electronics industry.
    await tester.tap(find.text('Serial / IMEI numbers'));
    await flush();
    expect(store.pack.serials, isTrue);
    expect(store.business!.packId, 'electronics');

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
