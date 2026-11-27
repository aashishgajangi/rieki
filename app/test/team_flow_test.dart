import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/team/team_screens.dart';
import 'package:rieki/main.dart';
import 'package:rieki_core/rieki_core.dart';

// docs/09 on screen: who is using Rieki, PIN, a cashier's menu, adding a person.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
  });

  testWidgets('who is using Rieki → PIN → a cashier sees billing, not settings; owner adds a person', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'));
    db.into(db.proLicence).insert(ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3));
    final store = RiekiStore(db);
    Future<void> flush([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await flush();
    // Started, not awaited inside runAsync (test-zone database), then flushed.
    store.team.add(name: 'Aashish', role: Role.owner, pin: '7305').then((_) => store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821'));
    await flush(12);
    await tester.pumpWidget(RiekiApp(store: store));
    await flush();
    expect(find.text('Who is using Rieki?'), findsOneWidget);

    Future<void> logIn(String name, String pin) async {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('pin')), pin);
      await tester.tap(find.text('OK'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300))); // the slow PIN hash
      await tester.pumpAndSettle();
    }

    await logIn('Ravi', '1111');
    expect(find.text('Wrong PIN'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('pin')), '4821');
    await tester.tap(find.text('OK'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(store.currentStaff?.name, 'Ravi');
    final rail = find.byType(NavigationRail);
    expect(find.descendant(of: rail, matching: find.text('Billing')), findsOneWidget);
    for (final hidden in ['Settings', 'Reports', 'Purchase', 'Items']) {
      expect(find.descendant(of: rail, matching: find.text(hidden)), findsNothing, reason: hidden);
    }

    // Switch person: back to the question; the owner sees everything.
    store.logOut();
    await flush(2);
    expect(find.text('Who is using Rieki?'), findsOneWidget);
    await logIn('Aashish', '7305');
    expect(find.descendant(of: find.byType(NavigationRail), matching: find.text('Settings')), findsOneWidget);

    // Settings → Team: add a store keeper.
    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: TeamScreen())));
    await flush(2);
    expect(find.text('Ravi'), findsOneWidget);
    await tester.tap(find.text('Add a person'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    await tester.enterText(find.descendant(of: dialog, matching: find.widgetWithText(TextField, 'Name')), 'Mohan');
    await tester.tap(find.descendant(of: dialog, matching: find.text('Cashier')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Store / production').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: dialog, matching: find.widgetWithText(TextField, 'PIN (4 to 6 digits)')), '5719');
    await tester.enterText(find.descendant(of: dialog, matching: find.widgetWithText(TextField, 'PIN again')), '5719');
    await tester.tap(find.text('Save'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await flush(4);
    final mohan = store.staff.firstWhere((s) => s.name == 'Mohan');
    expect(mohan.role, Role.store);
    expect(store.rightsOf(mohan), {Right.purchases, Right.stock});

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });

  testWidgets('phone, cashier with 3 sections: More opens; Log out works (owner found 2026-11-27)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'));
    db.into(db.proLicence).insert(ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3));
    final store = RiekiStore(db);
    Future<void> flush([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await flush();
    store.team.add(name: 'Aashish', role: Role.owner, pin: '7305').then((_) => store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821'));
    await flush(12);
    store.logIn(store.staff.firstWhere((s) => s.name == 'Ravi'));
    await tester.pumpWidget(RiekiApp(store: store));
    await flush();
    final bar = find.byType(NavigationBar);
    // Home, Billing, Customers and More — More right after them.
    expect(find.descendant(of: bar, matching: find.text('More')), findsOneWidget);
    // Home shows who is in, with Log out.
    expect(find.text('Cashier'), findsOneWidget);
    await tester.tap(find.descendant(of: bar, matching: find.text('More')));
    await tester.pumpAndSettle();
    expect(find.text('Log out'), findsNWidgets(2)); // in the More menu (and Home behind it)
    await tester.tap(find.text('Log out').last);
    await tester.pumpAndSettle();
    expect(store.currentStaff, isNull);
    expect(find.text('Who is using Rieki?'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
