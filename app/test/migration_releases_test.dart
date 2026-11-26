import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

// Safety net (master plan Phase 0): books saved by released versions open
// with today's code, upgrade to exactly today's tables, and keep their data.
// Fixtures were made with each release's own code (Ladoo: count 100, bill 7).
// Add a fixture for every release that changes the schema.
const fixtures = {
  'book-v23-r1.1.3.sqlite': 23,
  'book-v26-r1.1.4.sqlite': 26,
  'book-v28-r1.1.5.sqlite': 28, // 1.1.5 code upgrading the 1.1.4 book
};

Future<Map<String, Set<String>>> shape(AppDatabase db) async {
  final out = <String, Set<String>>{};
  final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'").get();
  for (final t in tables.map((r) => r.read<String>('name'))) {
    out[t] = {
      for (final c in await db.customSelect('PRAGMA table_info("$t")').get())
        '${c.read<String>('name')} ${c.read<String>('type')} nn=${c.read<int>('notnull')} pk=${c.read<int>('pk')}',
    };
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Map<String, Set<String>> fresh;
  setUpAll(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get(); // runs onCreate
    fresh = await shape(db);
    await db.close();
  });

  for (final MapEntry(key: name, value: from) in fixtures.entries) {
    test('$name (schema v$from) upgrades to today and keeps its data', () async {
      final dir = Directory.systemTemp.createTempSync('rieki_mig');
      final file = File('${dir.path}/book.sqlite');
      File('test/fixtures/$name').copySync(file.path);

      final db = AppDatabase(NativeDatabase(file));
      final store = RiekiStore(db);
      while (!store.ready) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final v = (await db.customSelect('PRAGMA user_version').getSingle()).data.values.first;
      expect(v, db.schemaVersion);
      expect(await shape(db), fresh);
      expect((await db.customSelect('PRAGMA integrity_check').getSingle()).data.values.first, 'ok');
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);

      final ladoo = store.items.singleWhere((i) => i.name == 'Ladoo');
      expect(store.inventory.onHand('${ladoo.id}'), di(93));
      expect(store.sales.single.total, isNot(zero));
      expect(store.business!.name, 'Fixture Sweets');

      // Business switches (v29, docs/04): nothing saved, worked out from the
      // old industry — a food maker keeps food rules, recipes and batches.
      expect(store.business!.switches, isNull);
      expect(store.switches, switchesFromPack('food'));
      expect(store.pack.foodLabels, isTrue);
      expect(store.pack.formulaTerm, 'Recipe');
      expect(store.pack.production, isTrue);
      expect(store.modules, defaultModules(foodPack));

      // And it still works: one more bill.
      store.dispose();
      await db.close();
      dir.deleteSync(recursive: true);
    });
  }
}
