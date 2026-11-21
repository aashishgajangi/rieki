import 'dart:io';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/shell.dart';
import 'package:rieki_core/rieki_core.dart';

// Owner 2026-11-21: "after adding a product it is not showing in billing".
// A shop's item without a selling price was hidden with no hint; now it
// shows as "Set price". A maker's raw materials stay hidden unless searched.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
  });

  Future<void> run(WidgetTester tester, {required bool shop}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(
      shop
          ? BusinessesCompanion.insert(
              name: 'S',
              type: BusinessType.reseller,
              gstScheme: GstScheme.regular,
              stateCode: '27',
              packId: 'shop',
              modules: Value(modulesToText(modulesFromAnswers(pack: shopPack, makes: false, profit: true, labels: false, credit: true))),
            )
          : BusinessesCompanion.insert(name: 'B', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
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
    // Added while billing is open.
    db.saveItem(
      ItemsCompanion.insert(name: 'Pen', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(18), salePrice: Value(di(10))),
      const [],
    );
    db.saveItem(ItemsCompanion.insert(name: 'Pencil', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(18)), const []);
    await flush();
    expect(find.text('Pen'), findsOneWidget, reason: 'priced item shows at once');
    if (shop) {
      expect(find.text('Pencil'), findsOneWidget, reason: 'shop: every item is for sale');
      expect(find.text('Set price'), findsOneWidget);
    } else {
      expect(find.text('Pencil'), findsNothing, reason: 'maker: a raw material stays out of the way');
      await tester.enterText(find.byType(TextField).first, 'penc');
      await tester.pump();
      expect(find.text('Pencil'), findsOneWidget, reason: '…but search finds it');
    }
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  }

  testWidgets('shop: new items show in billing at once, priceless ones as "Set price"', (t) => run(t, shop: true));
  testWidgets('maker: priceless bought items only when searched', (t) => run(t, shop: false));
}
