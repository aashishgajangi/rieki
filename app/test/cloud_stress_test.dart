import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart';
import 'package:rieki/sync/cloud.dart';
import 'package:rieki/sync/link.dart';
import 'package:rieki/sync/sync_controller.dart';
import 'package:rieki_cloud/testing.dart';
import 'package:rieki_core/rieki_core.dart';

// Cloud sync under load (owner, 2026-11-27: "no skip anything, need to be
// verified"). The main and two helpers bill at random; helpers sync over
// Wi-Fi or through the cloud at random; the main takes in and publishes at
// random, sometimes all at the same moment; about 1 in 6 cloud requests
// fails — half before reaching the server, half after the server did the
// work but the reply was lost. The test keeps the real shelf ("truth").
// After everyone has synced: every bill exactly once on every device, no
// invoice number twice, stock equal to the shelf everywhere, ledgers add up,
// nothing left waiting in the cloud.
Future<void> settle([int ms = 40]) => Future<void>.delayed(Duration(milliseconds: ms));

/// A cloud connection that fails now and then.
class Flaky extends CloudClient {
  final Random rnd;
  bool on = true;
  int before = 0, after = 0;
  Flaky(Uri super.base, this.rnd);

  @override
  Future<CloudReply> send(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    Object? json,
    List<int>? bytes,
    Duration timeout = const Duration(minutes: 2),
  }) async {
    final flaky = on && path != '/v1/wait';
    if (flaky && rnd.nextInt(100) < 8) {
      before++;
      throw CloudError('No internet connection to the Rieki cloud.');
    }
    final r = await super.send(method, path, query: query, headers: headers, json: json, bytes: bytes, timeout: timeout);
    if (flaky && rnd.nextInt(100) < 8) {
      after++;
      throw CloudError('The Rieki cloud did not answer in time.'); // it did the work; the answer was lost
    }
    return r;
  }
}

class Device {
  final String name;
  final String path;
  final Flaky client;
  late AppDatabase db;
  late RiekiStore store;
  late SyncController ctl;
  Device(this.name, this.path, this.client);

  Future<void> open() async {
    db = AppDatabase(NativeDatabase(File(path)));
    store = RiekiStore(db);
    while (!store.ready || store.device == null) {
      await settle(20);
    }
  }

  Future<void> start() async {
    await open();
    ctl = SyncController(store: () => store, swapBook: _swap, auto: false, cloudFile: () async => File('$path.cloud'), cloudClient: client);
    await ctl.attach();
  }

  Future<void> _swap(File book, DeviceRow me) async {
    await SyncService.stampDevice(book, me);
    store.dispose();
    await db.close();
    await book.copy(path);
    await book.delete();
    await open();
  }

  int? idOf(String item) => store.items.where((i) => i.name == item).firstOrNull?.id;

  Future<void> close() async {
    ctl.dispose();
    store.dispose();
    await db.close();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final seed in [11, 2027]) {
    test('cloud stress: 3 devices, Wi-Fi and cloud mixed, failing requests, parallel syncs (seed $seed)', () async {
      final rnd = Random(seed);
      CloudLink.batch = 3; // small batches, so taking in pages through many
      final cloud = await TestCloud.start(waitFor: const Duration(milliseconds: 50));
      final dir = Directory.systemTemp.createTempSync('rieki_cloud_stress');
      Flaky flaky() => Flaky(cloud.address, Random(rnd.nextInt(1 << 30)));
      final main = Device('main', '${dir.path}/main.sqlite', flaky());
      await main.start();
      await main.db.saveBusiness(
        BusinessesCompanion.insert(name: 'Sai Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
      );
      await main.db.into(main.db.proLicence).insert(
        ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
      );
      final truth = <String, Rational>{};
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
        await newItem(main.db, n);
      }
      await settle();
      for (final n in ['Ladoo', 'Peda', 'Barfi']) {
        await main.store.stock.recordCount(main.idOf(n)!, di(1000));
        truth[n] = di(1000);
      }
      await settle();

      // Cloud on (no failures while setting up), then two helpers join on Wi-Fi.
      main.client.on = false;
      await main.ctl.turnOnCloud(cloud.token('owner-1'));
      final business = main.ctl.cloud.state!.business;
      final helpers = <Device>[];
      for (final n in ['A', 'B']) {
        final h = Device('helper $n', '${dir.path}/$n.sqlite', flaky());
        await h.start();
        h.client.on = false;
        final offer = await main.ctl.newOffer();
        await h.ctl.join(PairingOffer('127.0.0.1:${main.ctl.server.port}', offer.id, offer.secret, offer.business),
            name: 'Phone $n', safetyCopy: false);
        await settle();
        expect(h.ctl.cloud.on, isTrue, reason: '${h.name} got the cloud key');
        h.client.on = true;
        helpers.add(h);
      }
      main.client.on = true;
      final all = [main, ...helpers];

      var posted = 0, made = 0, viaCloud = 0, viaWifi = 0, takeIns = 0, together = 0;
      Future<void> bill(Device d) async {
        final known = truth.keys.where((n) => d.idOf(n) != null).toList();
        final item = known[rnd.nextInt(known.length)];
        final q = di(1 + rnd.nextInt(3));
        await d.store.salesSvc.post(
          SaleDraft()
            ..date = DateTime(2026, 11, 27, 11)
            ..lines.add(SaleLineDraft()
              ..itemId = d.idOf(item)!
              ..qty = q
              ..unit = 'pcs'
              ..price = di(15)
              ..gstRate = di(5))
            ..paid[PayMode.cash] = q * di(15),
        );
        truth[item] = truth[item]! - q;
        posted++;
      }

      Future<void> cloudSync(Device h) async {
        h.ctl.viaCloudAt = DateTime.now(); // away from the shop Wi-Fi
        await h.ctl.syncNow(quiet: true);
        viaCloud++;
      }

      Future<void> wifiSync(Device h) async {
        h.ctl.viaCloudAt = null;
        await h.ctl.syncNow(quiet: true);
        viaWifi++;
      }

      Future<void> takeIn() async {
        try {
          await main.ctl.cloudTakeIn();
        } on CloudError {
          // failed now: the entries stay in the cloud for the next time
        }
        takeIns++;
      }

      for (var step = 0; step < 160; step++) {
        final roll = rnd.nextInt(100);
        final h = helpers[rnd.nextInt(2)];
        if (roll < 45) {
          await bill(all[rnd.nextInt(3)]);
        } else if (roll < 50) {
          final d = all[rnd.nextInt(3)];
          final n = '${d == main ? 'M' : d.store.device!.seriesCode}${++made}';
          final id = await newItem(d.db, n);
          await settle();
          await d.store.stock.recordCount(id, di(200));
          truth[n] = di(200);
        } else if (roll < 68) {
          await cloudSync(h);
        } else if (roll < 76) {
          await wifiSync(h);
        } else if (roll < 86) {
          await takeIn();
        } else if (roll < 92) {
          await main.ctl.cloudPublish();
        } else {
          // Everything at the same moment: a helper through the cloud, the
          // other on Wi-Fi, the main taking in and publishing, a bill on the main.
          await Future.wait([cloudSync(h), wifiSync(helpers.firstWhere((x) => x != h)), takeIn(), main.ctl.cloudPublish(), bill(main)]);
          together++;
        }
        await settle(5);
      }

      // Back to normal: no failures; everyone syncs through the cloud until
      // nothing is left anywhere.
      for (final d in all) {
        d.client.on = false;
      }
      for (var round = 0; round < 4; round++) {
        for (final h in helpers) {
          await cloudSync(h);
        }
        await takeIn();
        await main.ctl.cloudPublish();
        for (final h in helpers) {
          await cloudSync(h);
        }
      }
      await settle(150);

      // Nothing waits: not in an outbox, not in the cloud.
      for (final h in helpers) {
        expect(await h.store.sync.pending(), isEmpty, reason: '${h.name} outbox');
        expect(h.ctl.cloudWaiting, isFalse, reason: h.name);
        expect(await cloud.store.decided(business, h.store.device!.deviceId), isEmpty, reason: '${h.name} decided');
      }
      expect(await cloud.store.newEntries(business, limit: 100000), isEmpty, reason: 'cloud mailbox');
      expect(await main.store.sync.problems(), isEmpty, reason: 'nothing held back');

      // Every bill exactly once, everywhere; no number twice.
      for (final d in all) {
        final nos = d.store.sales.map((s) => s.invoiceNo).toList();
        expect(nos.length, posted, reason: 'every bill once on ${d.name}');
        expect(nos.toSet().length, posted, reason: 'no invoice number twice on ${d.name}');
      }
      final names = main.store.items.map((i) => i.name).toList();
      expect(names.toSet().length, names.length, reason: 'no item doubled');
      expect(names.toSet(), truth.keys.toSet());
      for (final n in truth.keys) {
        final m = main.idOf(n)!;
        expect(main.store.inventory.onHand('$m'), truth[n], reason: '$n on main');
        final moves = await (main.db.select(main.db.stockMovements)..where((x) => x.itemId.equals(m))).get();
        expect(sumOf(moves.map((x) => x.qty)), truth[n], reason: '$n ledger');
        for (final h in helpers) {
          expect(h.store.inventory.onHand('${h.idOf(n)}'), truth[n], reason: '$n on ${h.name}');
        }
      }
      final failed = all.fold(0, (a, d) => a + d.client.before + d.client.after);
      final lost = all.fold(0, (a, d) => a + d.client.after);
      // ignore: avoid_print
      print('seed $seed: $posted bills, $made new items, $viaCloud cloud syncs, $viaWifi Wi-Fi syncs, '
          '$takeIns take-ins, $together all-at-once, $failed failed requests ($lost after the server did the work)');

      for (final d in all) {
        await d.close();
      }
      await cloud.close();
      CloudLink.batch = 200;
      dir.deleteSync(recursive: true);
    }, timeout: const Timeout(Duration(minutes: 8)));
  }
}
