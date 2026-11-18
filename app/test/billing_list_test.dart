import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/features/billing/billing_screen.dart' show ProductTile;
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/main.dart';
import 'package:rieki_core/rieki_core.dart';

/// Billing's product list: semi-finished goods with no selling price (dough,
/// used inside the bread recipe) stay out of the way — but can be searched.
Future<void> _loadRoboto() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/development/flutter';
  final loader = FontLoader('Roboto');
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
    final bytes = File('$root/bin/cache/artifacts/material_fonts/$f').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('billing list hides unpriced semi-finished items unless searched', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(_loadRoboto);
    final db = AppDatabase(NativeDatabase.memory());
    final store = RiekiStore(db);
    await tester.pumpWidget(RiekiApp(store: store));
    loadSampleBakery(db).then(
      (_) => db.saveBusiness(
        BusinessesCompanion.insert(name: 'Sai Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byType(NavigationDestination).at(1));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    final dough = find.widgetWithText(ProductTile, 'Bread dough');
    expect(find.widgetWithText(ProductTile, 'Bread loaf 400 g'), findsOneWidget);
    expect(dough, findsNothing);
    await tester.enterText(find.byType(TextField).first, 'dough');
    await tester.pump(const Duration(milliseconds: 300));
    expect(dough, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });

  testWidgets('out of stock while billing: Add stock right there, then save', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(_loadRoboto);
    final db = AppDatabase(NativeDatabase.memory());
    final store = RiekiStore(db);
    await tester.pumpWidget(RiekiApp(store: store));
    loadSampleBakery(db).then(
      (_) => db.saveBusiness(
        BusinessesCompanion.insert(name: 'Sai Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
      ),
    );
    Future<void> flush([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await flush(12);
    final bread = store.items.firstWhere((i) => i.name == 'Bread loaf 400 g');
    (db.update(db.items)..where((i) => i.id.equals(bread.id))).write(ItemsCompanion(salePrice: Value(di(40))));
    await flush();
    await tester.tap(find.byType(NavigationDestination).at(1));
    await flush();
    await tester.tap(find.widgetWithText(ProductTile, 'Bread loaf 400 g'));
    await tester.pump();
    await tester.tap(find.text('Review bill'));
    await flush();
    expect(find.textContaining('in stock'), findsWidgets);
    expect(find.text('Record batch'), findsOneWidget); // bread has a recipe
    expect(find.text('Add purchase'), findsNothing); // made here, not bought
    await tester.tap(find.text('Count stock'));
    await flush();
    await tester.enterText(find.byType(TextField).last, '5');
    await tester.tap(find.text('Save stock'));
    await flush(10);
    expect(store.inventory.onHand('${bread.id}'), di(5));
    expect(find.text('Count stock'), findsNothing);
    expect(find.textContaining('Save bill'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
