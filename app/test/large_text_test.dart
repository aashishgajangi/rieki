import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/shell.dart';
import 'package:rieki/theme.dart';
import 'package:rieki_core/rieki_core.dart';

// UI best practice: every main section works on a phone with large text
// (owners often raise the font size). Any overflow fails the test.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Settings asks the platform for the backup folder and printers.
  setUpAll(() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
    m.setMockMethodCallHandler(const MethodChannel('net.nfet.printing'), (_) async => <String, Object?>{});
  });

  for (final scale in [1.3, 1.6]) {
    testWidgets('phone, text ×$scale: every section lays out', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340); // ~ Pixel 6a
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      db.saveBusiness(
        BusinessesCompanion.insert(name: 'Sai Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
      );
      loadSampleBakery(db);
      final store = RiekiStore(db);
      Future<void> flush([int n = 6]) async {
        for (var i = 0; i < n; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await flush(10);
      await tester.pumpWidget(
        AppScope(
          store: store,
          child: MaterialApp(
            theme: buildTheme(Brightness.light),
            builder: (context, child) =>
                MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
            home: const AppShell(),
          ),
        ),
      );
      await flush();
      final problems = <String>[];
      void check(String where) {
        final e = tester.takeException();
        if (e != null) problems.add('$where: ${'$e'.split('\n').first}');
      }

      check('Home');
      // Bottom bar sections, then the rest from "More".
      for (final label in ['Billing', 'Production', 'Purchase']) {
        await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
        await flush(4);
        check(label);
      }
      for (final label in ['Stock', 'Recipes', 'Customers', 'Items', 'Suppliers', 'Reports', 'Expenses', 'Settings']) {
        await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
        await flush(3);
        final item = find.descendant(of: find.byType(BottomSheet), matching: find.text(label));
        await tester.ensureVisible(item); // the sheet scrolls with large text
        await tester.pump();
        await tester.tap(item);
        await flush(4);
        check(label);
      }
      expect(problems, isEmpty, reason: problems.join('\n'));

      await tester.pumpWidget(const SizedBox());
      store.dispose();
      await tester.pump(Duration.zero);
    });
  }
}
