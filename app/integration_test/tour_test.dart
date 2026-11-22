import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/main.dart';
import 'package:rieki/tour/tour.dart';

// The guided example on a real phone, from the first setup screen: it runs
// in its own practice book, every step works, and "Start my real business"
// deletes the practice book and returns to an untouched real book.
// Run only on the test phone (it opens the app's real book, read-only here).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester t, [int ms = 600]) async {
    await t.pump(Duration(milliseconds: ms));
    await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));
  }

  for (final (kind, label) in [(TourKind.shop, 'I buy and sell (stationery shop)'), (TourKind.maker, 'I make products (sweet shop)')]) {
    testWidgets('guided example (${kind.name}) from the setup screen', (t) async {
      await t.pumpWidget(const AppHost());
      await settle(t, 2500);
      // An empty real book: the setup wizard with the example offer.
      expect(find.text('Welcome to Rieki'), findsOneWidget);
      await t.ensureVisible(find.text(label));
      await t.tap(find.text(label));
      await settle(t, 3000);
      final practice = File(await AppDatabase.practiceFilePath());
      expect(practice.existsSync(), isTrue);

      final tour = t.state<AppHostState>(find.byType(AppHost)).tour;
      expect(tour.kind, kind);
      while (true) {
        final step = tour.step;
        expect(find.text(step.title), findsOneWidget);
        if (step.action.isNotEmpty) {
          await t.tap(find.text(step.action));
          await settle(t, 1500);
          expect(tour.error, isNull, reason: step.title);
          expect(tour.shown, isTrue, reason: step.title);
        }
        if (tour.last) break;
        await t.tap(find.text('Next'));
        await settle(t);
      }
      await t.tap(find.text('Start my real business'));
      await settle(t, 2000);
      expect(tour.active, isFalse);
      expect(practice.existsSync(), isFalse, reason: 'practice book deleted');
      expect(find.text('Welcome to Rieki'), findsOneWidget, reason: 'back to the untouched real book');
    });
  }
}
