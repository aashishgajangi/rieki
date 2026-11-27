import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart';
import 'package:rieki/sync/cloud.dart';
import 'package:rieki/sync/link.dart';
import 'package:rieki/sync/seal.dart';
import 'package:rieki/sync/sync_controller.dart';
import 'package:rieki_cloud/testing.dart';
import 'package:rieki_core/rieki_core.dart';

// Cloud sync (docs/10-cloud.md) against the real cloud server, run here on
// 127.0.0.1 with an in-memory store: turn on, a helper away from the shop
// Wi-Fi bills through the cloud, the main takes it in, restore on a new
// phone with the recovery code. The server only ever holds sealed bytes.
Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

class Device {
  final String path;
  final Uri cloud;
  late AppDatabase db;
  late RiekiStore store;
  late SyncController ctl;
  Device(this.path, this.cloud);

  Future<void> open() async {
    db = AppDatabase(NativeDatabase(File(path)));
    store = RiekiStore(db);
    while (!store.ready || store.device == null) {
      await settle(20);
    }
  }

  Future<void> start() async {
    await open();
    ctl = SyncController(
      store: () => store,
      swapBook: _swap,
      auto: false,
      cloudFile: () async => File('$path.cloud'),
      cloudClient: CloudClient(cloud),
    );
    await ctl.attach();
  }

  int swaps = 0;
  Future<void> _swap(File book, DeviceRow me) async {
    swaps++;
    await SyncService.stampDevice(book, me);
    store.dispose();
    await db.close();
    await book.copy(path);
    await book.delete();
    await open();
  }

  Future<void> close() async {
    ctl.dispose();
    store.dispose();
    await db.close();
  }
}

SaleDraft cashBill(int item, int qty) => SaleDraft()
  ..date = DateTime(2026, 11, 9, 11)
  ..lines.add(SaleLineDraft()
    ..itemId = item
    ..qty = di(qty)
    ..unit = 'pcs'
    ..price = di(15)
    ..gstRate = di(5))
  ..paid[PayMode.cash] = di(15 * qty);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('recovery code: the key back, typos caught, look-alike letters forgiven', () {
    for (var i = 0; i < 20; i++) {
      final key = randomBytes(32);
      final code = recoveryCode(key);
      expect(code, matches(RegExp(r'^([0-9A-Z]{5}-){10}[0-9A-Z]{5}$')));
      expect(keyFromRecoveryCode(code), key);
      expect(keyFromRecoveryCode(code.toLowerCase().replaceAll('-', ' ')), key);
      expect(keyFromRecoveryCode(code.replaceAll('0', 'O').replaceAll('1', 'I')), key);
      // One wrong character is noticed (2 check bytes).
      final wrong = code.replaceRange(3, 4, code[3] == 'A' ? 'B' : 'A');
      expect(keyFromRecoveryCode(wrong), isNull);
    }
    expect(keyFromRecoveryCode('too short'), isNull);
  });

  test('cloud settings: saves at the same moment never collide', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_cloud_save');
    final f = File('${dir.path}/book.sqlite.cloud');
    final link = CloudLink(store: () => throw UnimplementedError(), file: () async => f);
    link.state = CloudState(business: 'b-123456', key: randomBytes(32), device: 'd-123456', secret: 's' * 20);
    await Future.wait([
      for (var i = 0; i < 50; i++)
        () async {
          link.state!.changes = i;
          await link.save();
        }(),
    ]);
    expect((await CloudState.load(f))!.business, 'b-123456');
    expect(dir.listSync().where((e) => e.path.endsWith('.tmp')), isEmpty);
    dir.deleteSync(recursive: true);
  });

  test('turn on, sync through the cloud away from the shop, restore on a new phone', () async {
    final cloud = await TestCloud.start();
    final dir = Directory.systemTemp.createTempSync('rieki_cloud');
    final pc = Device('${dir.path}/pc.sqlite', cloud.address);
    final phone = Device('${dir.path}/phone.sqlite', cloud.address);

    await pc.start();
    await pc.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Sai Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    final ladoo = await pc.db.saveItem(
      ItemsCompanion.insert(
        name: 'Ladoo',
        kind: ItemKind.purchased,
        stockUnit: 'pcs',
        tracking: Tracking.batch,
        gstRate: di(5),
        standardCost: Value(di(10)),
        salePrice: Value(di(15)),
      ),
      const [],
    );
    await pc.db.into(pc.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await settle();
    await pc.store.stock.recordCount(ladoo, di(50));
    await settle();

    // The owner turns the cloud on at the PC (main) with their login.
    final code = await pc.ctl.turnOnCloud(cloud.token('owner-1'));
    expect(keyFromRecoveryCode(code), isNotNull);
    expect(pc.ctl.cloud.on, isTrue);
    final business = pc.ctl.cloud.state!.business;
    expect(await cloud.store.ownerOf(business), 'owner-1');
    expect(await cloud.store.bookVersion(business), isNotNull);
    // The server holds sealed bytes only: no business name, no SQLite header.
    final stored = String.fromCharCodes((await cloud.store.book(business))!);
    expect(stored.contains('SQLite format'), isFalse);
    expect(stored.contains('Sai Bakers'), isFalse);

    // The phone joins on the shop Wi-Fi; its first sync brings the cloud key.
    await phone.start();
    final offer = await pc.ctl.newOffer();
    await phone.ctl.join(PairingOffer('127.0.0.1:${pc.ctl.server.port}', offer.id, offer.secret, offer.business),
        name: 'Counter phone', safetyCopy: false);
    await settle();
    expect(phone.ctl.lastError, isNull);
    expect(phone.ctl.cloud.on, isTrue);
    expect(phone.ctl.cloud.state!.business, business);
    expect(phone.ctl.cloud.state!.key, pc.ctl.cloud.state!.key);
    expect(phone.ctl.cloud.state!.secret, isNot(pc.ctl.cloud.state!.secret));
    expect(File('${phone.path}.cloud').existsSync(), isTrue);

    // Away from the shop: the PC can't be reached on Wi-Fi.
    await pc.ctl.server.stop();
    await phone.store.salesSvc.post(cashBill(ladoo, 3));
    await phone.ctl.syncNow();
    expect(phone.ctl.lastError, isNull);
    expect(phone.ctl.cloudWaiting, isTrue); // in the cloud, for the main
    expect(await phone.store.sync.pending(), isNotEmpty);
    final entries = await cloud.store.newEntries(business);
    expect(entries, isNotEmpty);
    expect(entries.every((e) => !String.fromCharCodes(e.sealed).contains('INV-A')), isTrue);

    // The PC takes it in (it waits on the cloud) and publishes its book.
    expect(await pc.ctl.cloudTakeIn(), greaterThan(0));
    await settle();
    expect(pc.store.sales.single.invoiceNo, 'INV-A/26-27/0001');
    expect(pc.store.inventory.onHand('$ladoo'), di(47));
    // Nothing waits any more.
    expect(await cloud.store.newEntries(business), isEmpty);

    // The phone's next sync takes in the PC's book through the cloud.
    await phone.ctl.syncNow();
    await settle();
    expect(phone.ctl.lastError, isNull);
    expect(phone.ctl.cloudWaiting, isFalse);
    expect(await phone.store.sync.pending(), isEmpty);
    expect(phone.store.sales.single.invoiceNo, 'INV-A/26-27/0001');
    expect(phone.store.inventory.onHand('$ladoo'), di(47));
    expect(phone.swaps, 0);
    expect(await cloud.store.decided(business, phone.store.device!.deviceId), isEmpty); // forgotten

    // The PC bills; the phone, still away, sees it.
    await pc.store.salesSvc.post(cashBill(ladoo, 2));
    await pc.ctl.cloudPublish();
    await phone.ctl.syncNow();
    await settle();
    expect(phone.store.inventory.onHand('$ladoo'), di(45));

    // The phone and the PC are lost. A new phone: owner login + recovery code.
    final fresh = Device('${dir.path}/new.sqlite', cloud.address);
    await fresh.start();
    final mine = await CloudLink.businesses(cloud.token('owner-1'), client: CloudClient(cloud.address));
    expect(mine.single['id'], business);
    // Someone else's login doesn't get it; a wrong code doesn't open it.
    await expectLater(
      fresh.ctl.restoreFromCloud(cloud.token('owner-2'), business, code, safetyCopy: false),
      throwsA(isA<CloudError>()),
    );
    final other = recoveryCode(randomBytes(32));
    await expectLater(
      fresh.ctl.restoreFromCloud(cloud.token('owner-1'), business, other, safetyCopy: false),
      throwsA(isA<CloudError>().having((e) => '$e', 'message', contains('does not open'))),
    );
    await fresh.ctl.restoreFromCloud(cloud.token('owner-1'), business, code, safetyCopy: false);
    await settle();
    expect(fresh.store.business?.name, 'Sai Bakers');
    expect(fresh.store.device!.role, DeviceRole.main);
    expect(fresh.store.inventory.onHand('$ladoo'), di(45));
    expect(fresh.store.sales, hasLength(2));
    expect(fresh.ctl.cloud.on, isTrue);
    // The new phone is the main on the cloud now; the old PC is not.
    expect((await cloud.store.devices(business)).where((d) => d.main).single.id, fresh.store.device!.deviceId);

    await fresh.close();
    await phone.close();
    await pc.close();
    await cloud.close();
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('hand-over on Wi-Fi moves the main on the cloud too; a removed device is locked out', () async {
    final cloud = await TestCloud.start();
    final dir = Directory.systemTemp.createTempSync('rieki_cloud');
    final pc = Device('${dir.path}/pc.sqlite', cloud.address);
    final phone = Device('${dir.path}/phone.sqlite', cloud.address);
    await pc.start();
    await pc.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Sai Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    await pc.db.into(pc.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await settle();
    await pc.ctl.turnOnCloud(cloud.token('owner-1'));
    final business = pc.ctl.cloud.state!.business;
    await phone.start();
    final offer = await pc.ctl.newOffer();
    await phone.ctl.join(PairingOffer('127.0.0.1:${pc.ctl.server.port}', offer.id, offer.secret, offer.business),
        name: 'Counter phone', safetyCopy: false);
    await settle();
    expect(phone.ctl.cloud.on, isTrue);

    await phone.ctl.makeThisMain();
    await settle(600);
    expect(phone.store.device!.role, DeviceRole.main);
    expect((await cloud.store.devices(business)).where((d) => d.main).single.id, phone.store.device!.deviceId);
    // The new main publishes; the old one may not any more.
    await phone.ctl.cloudPublish();
    expect(phone.ctl.cloudError, isNull);

    // The new main removes the PC: the cloud refuses it from then on.
    await phone.ctl.unpair(pc.store.device!.deviceId);
    expect(phone.ctl.cloudError, isNull);
    expect((await cloud.store.devices(business)).map((d) => d.id), isNot(contains(pc.store.device!.deviceId)));

    await phone.close();
    await pc.close();
    await cloud.close();
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
