import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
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
}
