import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/backup_service.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart';
import 'package:rieki_core/rieki_core.dart';

// Sync stress (master plan Phase 0 step 5): main + two helpers do random
// bills, counts, new items and price changes; syncs happen at random and
// some replies are lost (main took the entries in, the helper never heard).
// The test keeps the real shelf ("truth"). After everyone has synced, every
// device's stock must equal the shelf, nothing may be doubled or lost, and
// every item's ledger must add up.
Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

Future<RiekiStore> open(AppDatabase db) async {
  final s = RiekiStore(db);
  while (!s.ready || s.device == null) {
    await settle(20);
  }
  return s;
}

class Device {
  final String name;
  final AppDatabase db;
  final RiekiStore store;
  Device(this.name, this.db, this.store);
  int? idOf(String item) => store.items.where((i) => i.name == item).firstOrNull?.id;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final seed in [7, 2026]) {
    test('sync stress: 3 devices, lost replies, random work (seed $seed)', () async {
      final rnd = Random(seed);
      final dir = Directory.systemTemp.createTempSync('rieki_sync_stress');
      final mainDb = AppDatabase(NativeDatabase(File('${dir.path}/main.sqlite')));
      await mainDb.saveBusiness(
        BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
      );
      final truth = <String, Rational>{};
      final price = <String, Rational>{};
      Future<int> newItem(AppDatabase db, String name) => db.saveItem(
        ItemsCompanion.insert(
          name: name,
          kind: ItemKind.purchased,
          stockUnit: 'pcs',
          tracking: Tracking.batch,
          gstRate: di(5),
          standardCost: Value(di(10)),
          salePrice: Value(di(15)),
        ),
        const [],
      );
      for (final n in ['Ladoo', 'Peda', 'Barfi']) {
        await newItem(mainDb, n);
      }
      final main = Device('main', mainDb, await open(mainDb));
      for (final n in ['Ladoo', 'Peda', 'Barfi']) {
        await main.store.stock.recordCount(main.idOf(n)!, di(1000));
        truth[n] = di(1000);
      }
      await settle();

      Future<Device> newHelper(String series) async {
        final book = await BackupService(mainDb).snapshotTo(File('${dir.path}/h$series.sqlite'));
        final probe = AppDatabase(NativeDatabase.memory());
        final me = (await probe.ensureDevice()).copyWith(role: DeviceRole.helper, seriesCode: series);
        await probe.close();
        await SyncService.stampDevice(book, me);
        final db = AppDatabase(NativeDatabase(book));
        return Device('helper $series', db, await open(db));
      }

      final helpers = [await newHelper('A'), await newHelper('B')];
      final all = [main, ...helpers];
      var posted = 0, lost = 0, full = 0, made = 0;

      Future<void> send(Device h) async {
        final res = await main.store.sync.replay(h.store.device!.deviceId, await h.store.sync.prepare());
        expect(res.problems, isEmpty, reason: '${h.name} → main');
        await settle(80);
      }

      Future<void> fullSync(Device h) async {
        await send(h);
        final f = await BackupService(mainDb).snapshotTo(File('${dir.path}/book-${DateTime.now().microsecondsSinceEpoch}.sqlite'));
        expect(await h.store.sync.takeInPlace(f, '192.168.1.2:47321'), isTrue);
        await settle(120);
        expect(await h.store.sync.pending(), isEmpty);
        full++;
      }

      for (var step = 0; step < 120; step++) {
        final d = all[rnd.nextInt(all.length)];
        final known = truth.keys.where((n) => d.idOf(n) != null).toList();
        final item = known[rnd.nextInt(known.length)];
        final id = d.idOf(item)!;
        final roll = rnd.nextInt(100);
        if (roll < 40) {
          final q = di(1 + rnd.nextInt(3));
          await d.store.salesSvc.post(
            SaleDraft()
              ..date = DateTime(2026, 11, 18, 11)
              ..lines.add(SaleLineDraft()
                ..itemId = id
                ..qty = q
                ..unit = 'pcs'
                ..price = di(15)
                ..gstRate = di(5))
              ..paid[PayMode.cash] = q * di(15),
          );
          truth[item] = truth[item]! - q;
          posted++;
        } else if (roll < 55) {
          final counted = truth[item]! - di(rnd.nextInt(3));
          await d.store.stock.recordCount(id, counted, note: 'stress');
          truth[item] = counted;
        } else if (roll < 62) {
          final n = '${d == main ? 'M' : d.store.device!.seriesCode}${++made}';
          final nid = await newItem(d.db, n);
          await settle();
          await d.store.stock.recordCount(nid, di(200));
          truth[n] = di(200);
        } else if (roll < 70 && d != main) {
          final p = di(10 + rnd.nextInt(40));
          await (d.db.update(d.db.items)..where((i) => i.id.equals(id))).write(ItemsCompanion(salePrice: Value(p)));
          price[item] = p;
        } else if (roll < 85 && d != main) {
          await send(d); // reply lost: the helper keeps its outbox and old book
          lost++;
        } else if (d != main) {
          await fullSync(d);
        }
        await settle(8);
      }

      // Everyone syncs (twice, so each helper also gets the other's work).
      for (var i = 0; i < 2; i++) {
        for (final h in helpers) {
          await fullSync(h);
        }
      }
      await settle(150);

      expect(await main.store.sync.problems(), isEmpty);
      final names = main.store.items.map((i) => i.name).toList();
      expect(names.toSet().length, names.length, reason: 'no item doubled');
      expect(names.toSet(), truth.keys.toSet());
      expect(main.store.sales.length, posted, reason: 'every bill once');
      expect(main.store.sales.map((s) => s.invoiceNo).toSet().length, posted);
      for (final n in truth.keys) {
        final m = main.idOf(n)!;
        expect(main.store.inventory.onHand('$m'), truth[n], reason: '$n on main');
        // Ledger adds up: opening + in − out = closing.
        final moves = await (mainDb.select(mainDb.stockMovements)..where((x) => x.itemId.equals(m))).get();
        expect(sumOf(moves.map((x) => x.qty)), truth[n], reason: '$n ledger');
        for (final h in helpers) {
          expect(h.store.inventory.onHand('${h.idOf(n)}'), truth[n], reason: '$n on ${h.name}');
        }
      }
      for (final MapEntry(key: n, value: p) in price.entries) {
        expect(main.store.items.firstWhere((i) => i.name == n).salePrice, p, reason: '$n price');
      }
      // ignore: avoid_print
      print('seed $seed: $posted bills, $lost lost replies, $full full syncs, $made new items');

      for (final x in all) {
        x.store.dispose();
        await x.db.close();
      }
      dir.deleteSync(recursive: true);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
