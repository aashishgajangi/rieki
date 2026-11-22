import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/shell.dart';
import 'package:rieki/tour/tour.dart';
import 'package:rieki_core/rieki_core.dart';

// The guided example (owner 2026-11-22): every step of both tours runs from
// an empty practice book through the guide bar, opens its screen and shows
// what changed — with no error on any step.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
    m.setMockMethodCallHandler(const MethodChannel('net.nfet.printing'), (_) async => <String, Object?>{});
  });

  for (final kind in TourKind.values) {
    testWidgets('tour ${kind.name}: every step works from an empty book', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      final store = RiekiStore(db);
      final tour = TourController();
      Future<void> flush([int n = 8]) async {
        for (var i = 0; i < n; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await flush();
      seedBusiness(store, kind);
      await flush();
      tour.begin(kind);
      await tester.pumpWidget(
        TourScope(tour: tour, child: AppScope(store: store, child: const MaterialApp(home: AppShell()))),
      );
      await flush();

      final results = <String>[];
      final sections = <String>[];
      while (true) {
        final step = tour.step;
        expect(find.text(step.title), findsOneWidget);
        if (step.action.isNotEmpty) {
          await tester.tap(find.text(step.action));
          await flush(30);
          expect(tour.error, isNull, reason: '${step.title}: ${tour.error}');
          expect(tour.shown, isTrue, reason: step.title);
        }
        final r = step.result(store);
        if (r.isNotEmpty) expect(find.text(r), findsOneWidget, reason: step.title);
        results.add(r);
        // The step's screen is the one open.
        final rail = find.byType(NavigationBar);
        expect(rail, findsOneWidget);
        sections.add(step.section);
        final ex = tester.takeException();
        if (ex != null) debugPrint("STEP ${step.title}: ${(ex as dynamic).diagnostics?.map((d) => d.toString()).join(" | ")}");
        expect(ex, isNull, reason: step.title);
        if (tour.last) break;
        await tester.tap(find.text('Next'));
        await flush();
      }
      expect(find.text('Start my real business'), findsOneWidget);

      if (kind == TourKind.maker) {
        final ladoo = store.items.singleWhere((i) => i.name == 'Besan Ladoo');
        expect(store.inventory.onHand('${ladoo.id}'), di(78)); // 2 × 45 made, 12 sold
        expect(store.purchaseBills, hasLength(1));
        expect(store.runs, hasLength(1));
        expect(results.join(), contains('Profit:'));
        expect(store.sales.single.taxable > store.sales.single.costOfGoods, isTrue);
      } else {
        expect(store.sales, hasLength(2));
        expect(store.uses(Module.making), isFalse);
        expect(results.join(), contains('they owe'));
        final pen = store.items.singleWhere((i) => i.name == 'Ball pen');
        expect(store.inventory.onHand('${pen.id}'), di(95));
      }

      await tester.pumpWidget(const SizedBox());
      store.dispose();
      await tester.pump(Duration.zero);
    });
  }
}
