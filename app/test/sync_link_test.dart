import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/backup_service.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart';
import 'package:rieki/sync/keep_alive.dart';
import 'package:rieki/sync/lan.dart';
import 'package:rieki/sync/link.dart';
import 'package:rieki/sync/seal.dart';
import 'package:rieki/sync/sync_controller.dart';
import 'package:rieki_core/rieki_core.dart';

// Wi-Fi sync step 3 (docs/07-sync-design.md): local network only, sealed
// messages, pairing by QR, sync, and handing over the main book — over real
// sockets on this machine.
Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

/// One "device": a database file, its live store, and its sync controller.
class Device {
  final String path;
  late AppDatabase db;
  late RiekiStore store;
  late SyncController ctl;
  final bool auto;
  Device(this.path, {this.auto = false});

  Future<void> open() async {
    db = AppDatabase(NativeDatabase(File(path)));
    store = RiekiStore(db);
    while (!store.ready || store.device == null) {
      await settle(20);
    }
  }

  Future<void> start() async {
    await open();
    ctl = SyncController(store: () => store, swapBook: _swap, auto: auto);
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

  test('only local addresses, never names or public ones', () {
    for (final ok in ['192.168.1.5:47321', '10.0.0.2:1', '172.20.1.1:80', '127.0.0.1:47321', '[fe80::1]:47321']) {
      expect(parseLocal(ok), isNotNull, reason: ok);
    }
    for (final bad in ['8.8.8.8:47321', '172.32.0.1:80', 'example.com:80', 'rieki.app:443', '192.168.1.5', '[2001:db8::1]:80']) {
      expect(parseLocal(bad), isNull, reason: bad);
    }
  });

  test('a public address is refused before any connection', () async {
    await expectLater(
      SyncClient.call('8.8.8.8:47321', '/sync', deviceId: 'x', key: 'AAAA', body: {}),
      throwsA(isA<SyncLinkError>()),
    );
  });

  test('sealed messages open only with the right key and label', () {
    final k = randomBytes(32);
    final m = seal(k, 'bill INV-A/26-27/0001'.codeUnits, '/sync');
    expect(String.fromCharCodes(unseal(k, m, '/sync')), 'bill INV-A/26-27/0001');
    expect(() => unseal(randomBytes(32), m, '/sync'), throwsA(isA<SealError>()));
    expect(() => unseal(k, m, '/handover'), throwsA(isA<SealError>()));
    final tampered = [...m]..[20] ^= 1;
    expect(() => unseal(k, tampered, '/sync'), throwsA(isA<SealError>()));
  });

  test('pair by QR, sync over Wi-Fi, then hand over the main book', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_link');
    final pc = Device('${dir.path}/pc.sqlite');
    final phone = Device('${dir.path}/phone.sqlite');

    // The shop PC: main book with a business, an item and stock.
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
    // Several devices need Rieki Pro.
    await pc.db.into(pc.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );    await settle();
    await pc.store.stock.recordCount(ladoo, di(50));
    await settle();

    // A new phone joins with the QR code (address made loopback for the test).
    await phone.start();
    final offer = await pc.ctl.newOffer();
    final qr = PairingOffer.decode(offer.encode())!;
    final local = PairingOffer('127.0.0.1:${pc.ctl.server.port}', qr.id, qr.secret, qr.business);
    await phone.ctl.join(local, name: 'Counter phone', safetyCopy: false);
    await settle();
    expect(phone.store.business?.name, 'Sai Bakers');
    expect(phone.store.device!.role, DeviceRole.helper);
    expect(phone.store.device!.seriesCode, 'A');
    expect(phone.store.inventory.onHand('$ladoo'), di(50));

    // The same QR code can't be used twice.
    await expectLater(
      SyncClient.pair(local, deviceId: 'someone-else', name: 'x'),
      throwsA(isA<SyncLinkError>()),
    );

    // Phone bills; sync sends it to the PC and brings the book back.
    await phone.store.salesSvc.post(cashBill(ladoo, 3));
    final open = phone.store;
    await phone.ctl.syncNow();
    await settle();
    expect(phone.ctl.lastError, isNull);
    // Taken in place: same open book, so the screens stay where they are.
    expect(identical(phone.store, open), isTrue);
    expect(phone.swaps, 0); // joining and syncing never swap the file
    expect(pc.store.sales.single.invoiceNo, 'INV-A/26-27/0001');
    expect(phone.store.sales.single.invoiceNo, 'INV-A/26-27/0001');
    expect(await phone.store.sync.pending(), isEmpty);
    expect(phone.store.inventory.onHand('$ladoo'), di(47));
    expect(pc.store.inventory.onHand('$ladoo'), di(47));

    // A helper with a newer Rieki than the main is told to update the main.
    final phoneKey = (await (phone.db.select(phone.db.pairedDevices)
              ..where((d) => d.deviceId.equals(phone.store.device!.deviceId)))
            .getSingle())
        .key;
    await expectLater(
      SyncClient.call(
        '127.0.0.1:${pc.ctl.server.port}',
        '/sync',
        deviceId: phone.store.device!.deviceId,
        key: phoneKey,
        body: {'proto': syncProtocol + 1, 'outbox': []},
      ),
      throwsA(isA<SyncLinkError>().having((e) => '$e', 'message', contains('Update Rieki on the main device'))),
    );

    // PC bills too; the phone sees it after the next sync.
    await pc.store.salesSvc.post(cashBill(ladoo, 2));
    await phone.ctl.syncNow();
    await settle();
    expect(phone.store.sales.map((s) => s.invoiceNo).toSet(), {'INV-A/26-27/0001', 'INV/26-27/0001'});
    expect(phone.store.inventory.onHand('$ladoo'), di(45));
    // Changes on the phone after an in-place sync are still sent.
    await phone.db.saveItem(
      ItemsCompanion.insert(name: 'Barfi', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(5)),
      const [],
    );
    await phone.ctl.syncNow();
    await settle();
    expect(pc.store.items.map((i) => i.name), contains('Barfi'));
    expect(phone.store.items.where((i) => i.name == 'Barfi'), hasLength(1));

    // The phone becomes the main device.
    await phone.store.salesSvc.post(cashBill(ladoo, 1));
    await phone.ctl.makeThisMain();
    await settle(200);
    expect(phone.store.device!.role, DeviceRole.main);
    expect(phone.store.device!.seriesCode, 'A'); // keeps its own series
    expect(pc.store.device!.role, DeviceRole.helper);
    expect(pc.store.device!.mainAddress, '127.0.0.1:${phone.ctl.server.port}');
    expect(phone.ctl.lastProblems, isEmpty);
    expect(phone.store.sales.map((s) => s.invoiceNo).toSet(), hasLength(3));

    // The PC, now a helper, still bills in INV/ and syncs to the phone.
    await pc.store.salesSvc.post(cashBill(ladoo, 4));
    expect((await pc.store.sync.pending()).single.docNo, 'INV/26-27/0002');
    await pc.ctl.syncNow();
    await settle();
    expect(pc.ctl.lastError, isNull);
    expect(phone.store.sales.map((s) => s.invoiceNo), contains('INV/26-27/0002'));
    expect(phone.store.inventory.onHand('$ladoo'), di(40));
    expect(pc.store.inventory.onHand('$ladoo'), di(40));

    // Unpaired devices are turned away.
    await phone.ctl.unpair(pc.store.device!.deviceId);
    await pc.ctl.syncNow(quiet: true);
    expect(pc.ctl.lastError, contains('Pair it again'));

    await pc.close();
    await phone.close();
    dir.deleteSync(recursive: true);
  });

  test('without Rieki Pro a second device cannot pair', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_link_free');
    final pc = Device('${dir.path}/pc.sqlite');
    final phone = Device('${dir.path}/phone.sqlite');
    await pc.start();
    await pc.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Free Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    await phone.start();
    final o = await pc.ctl.newOffer();
    final local = PairingOffer('127.0.0.1:${pc.ctl.server.port}', o.id, o.secret, o.business);
    await expectLater(
      phone.ctl.join(local, name: 'Phone', safetyCopy: false),
      throwsA(predicate((e) => e is SyncLinkError && e.message.contains('Rieki Pro'))),
    );
    expect(pc.store.pairedDevices.where((d) => d.deviceId == phone.store.device!.deviceId), isEmpty);
    await pc.close();
    await phone.close();
    dir.deleteSync(recursive: true);
  });

  test('joining never reloads the app — no endless re-sync loop', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_link_loop');
    final pc = Device('${dir.path}/pc.sqlite');
    final phone = Device('${dir.path}/phone.sqlite');
    await pc.start();
    await pc.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Loop Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    await pc.db.into(pc.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    // The phone runs like the real app: automatic syncing on.
    await phone.open();
    phone.ctl = SyncController(store: () => phone.store, swapBook: phone._swap);
    await phone.ctl.attach();
    final o = await pc.ctl.newOffer();
    await phone.ctl.join(PairingOffer('127.0.0.1:${pc.ctl.server.port}', o.id, o.secret, o.business), name: 'Phone', safetyCopy: false);
    final open = phone.store;
    await settle(3000);
    expect(phone.swaps, 0);
    expect(identical(phone.store, open), isTrue); // nothing reloaded the screens
    await pc.close();
    await phone.close();
    dir.deleteSync(recursive: true);
  });

  test('a computer without a camera: it shows its code, the main phone scans it and sends its offer', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_link_reverse');
    final phone = Device('${dir.path}/phone.sqlite'); // main, has the camera
    final pc = Device('${dir.path}/pc.sqlite'); // new, no camera
    await phone.start();
    await phone.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'),
    );
    await phone.db.into(phone.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await settle();
    await pc.start();

    // The PC shows its join code and waits.
    final listener = JoinListener();
    final shown = await listener.start('Computer (counter)');
    final scanned = JoinRequest.decode(shown.encode())!;
    expect(scanned.name, 'Computer (counter)');
    expect(PairingOffer.decode(shown.encode()), isNull); // never mistaken for a main's code
    expect(JoinRequest.decode('{"rieki":1,"j":"8.8.8.8:80","s":"AA=="}'), isNull); // local network only

    // The phone scans it and sends its one-time offer (addresses made loopback for the test).
    final port = int.parse(scanned.address.split(':').last);
    final offer = await phone.ctl.newOffer();
    // A wrong secret is refused; the PC keeps waiting.
    await expectLater(
      SyncClient.sendOffer(JoinRequest('127.0.0.1:$port', randomBytes(32), ''), offer),
      throwsA(isA<SyncLinkError>()),
    );
    await SyncClient.sendOffer(JoinRequest('127.0.0.1:$port', scanned.secret, scanned.name), offer);
    final got = await listener.offer.timeout(const Duration(seconds: 5));
    await listener.stop();
    expect(got.id, offer.id);

    // Then the PC pairs exactly as after scanning the phone's QR.
    await pc.ctl.join(PairingOffer('127.0.0.1:${phone.ctl.server.port}', got.id, got.secret, got.business), name: 'Computer (counter)', safetyCopy: false);
    await settle();
    expect(pc.store.business?.name, 'Om Mobiles');
    expect(pc.store.device!.role, DeviceRole.helper);
    expect(phone.store.pairedDevices.any((d) => d.name == 'Computer (counter)'), isTrue);

    await phone.close();
    await pc.close();
    dir.deleteSync(recursive: true);
  });

  test('instant sync: a bill on either device reaches the other in seconds; quiet when nothing changes', () async {
    SyncServer.waitFor = const Duration(seconds: 2);
    addTearDown(() => SyncServer.waitFor = const Duration(seconds: 25));
    final dir = Directory.systemTemp.createTempSync('rieki_instant');
    final phone = Device('${dir.path}/phone.sqlite'); // main
    final pc = Device('${dir.path}/pc.sqlite', auto: true); // helper, syncs on its own
    await phone.start();
    await phone.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'),
    );
    final cover = await phone.db.saveItem(
      ItemsCompanion.insert(
        name: 'Cover',
        kind: ItemKind.purchased,
        stockUnit: 'pcs',
        tracking: Tracking.none,
        gstRate: di(5),
        standardCost: Value(di(10)),
        salePrice: Value(di(15)),
      ),
      const [],
    );
    await phone.db.into(phone.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await settle();
    await phone.store.stock.recordCount(cover, di(20));
    await settle();

    await pc.start();
    final o = await phone.ctl.newOffer();
    await pc.ctl.join(PairingOffer('127.0.0.1:${phone.ctl.server.port}', o.id, o.secret, o.business), name: 'Counter PC', safetyCopy: false);
    await pc.ctl.attach(syncFirst: false); // what the app does once joined
    await settle(300);

    Future<void> until(bool Function() ok, String what) async {
      final end = DateTime.now().add(const Duration(seconds: 8));
      while (!ok()) {
        if (DateTime.now().isAfter(end)) fail('not in time: $what');
        await settle(100);
      }
    }

    // A bill on the main reaches the PC without anyone pressing Sync.
    await phone.store.salesSvc.post(cashBill(cover, 2));
    await until(() => pc.store.sales.length == 1, 'main bill on the PC');
    expect(pc.store.inventory.onHand('$cover'), di(18));

    // A bill on the PC reaches the main a moment later.
    await pc.store.salesSvc.post(cashBill(cover, 1));
    await until(() => phone.store.sales.length == 2, 'PC bill on the main');
    await until(() => pc.store.sales.length == 2, 'main book back on the PC');
    expect(phone.store.inventory.onHand('$cover'), di(17));

    // Nothing changes: no syncing round and round (only `/wait` calls).
    await settle(1500);
    final last = pc.ctl.lastSync;
    await settle(4500); // two quiet waits
    expect(pc.ctl.lastSync, last);
    expect(pc.ctl.lastError, isNull);

    await pc.close();
    await phone.close();
    dir.deleteSync(recursive: true);
  });

  test('smooth sync: saving during a sync is never refused or lost; an unchanged book is not sent again', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_smooth');
    final phone = Device('${dir.path}/phone.sqlite'); // main
    final pc = Device('${dir.path}/pc.sqlite'); // helper
    await phone.start();
    await phone.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'),
    );
    final cover = await phone.db.saveItem(
      ItemsCompanion.insert(
        name: 'Cover',
        kind: ItemKind.purchased,
        stockUnit: 'pcs',
        tracking: Tracking.none,
        gstRate: di(5),
        standardCost: Value(di(10)),
        salePrice: Value(di(15)),
      ),
      const [],
    );
    await phone.db.into(phone.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await settle();
    await phone.store.stock.recordCount(cover, di(50));
    await settle();
    await pc.start();
    final o = await phone.ctl.newOffer();
    final main = '127.0.0.1:${phone.ctl.server.port}';
    await pc.ctl.join(PairingOffer(main, o.id, o.secret, o.business), name: 'Counter PC', safetyCopy: false);
    await settle();

    // 1. A bill saved while a sync is running: not refused, and not lost.
    await pc.store.salesSvc.post(cashBill(cover, 1));
    final running = pc.ctl.syncNow();
    await pc.store.salesSvc.post(cashBill(cover, 2)); // no "wait a moment" any more
    await running;
    await settle();
    expect(pc.ctl.lastError, isNull);
    await pc.ctl.syncNow(); // the next sync (the app does it 2 s later on its own)
    await settle();
    expect(phone.store.sales.map((x) => x.total).toList()..sort(), [di(15), di(30)]);
    expect(pc.store.sales.length, 2);
    expect(await pc.store.sync.pending(), isEmpty);
    expect(phone.store.inventory.onHand('$cover'), di(47));

    // 2. The take-in itself refuses a book when something newer was saved
    //    here: nothing changes, the entry stays for the next sync.
    final snap = File('${dir.path}/main-book.sqlite');
    await BackupService(phone.db).snapshotTo(snap);
    await pc.store.salesSvc.post(cashBill(cover, 3));
    await settle();
    final waiting = await pc.store.sync.pending();
    expect(waiting, isNotEmpty);
    await expectLater(pc.store.sync.takeInPlace(snap, main, sentUpTo: 0), throwsA(isA<SyncChanged>()));
    await settle();
    expect(pc.store.sales.length, 3);
    expect((await pc.store.sync.pending()).length, waiting.length);
    await pc.ctl.syncNow();
    await settle();
    expect(phone.store.sales.length, 3);

    // 3. Nothing new either way: the main answers "same", no book is sent.
    final key = (await (pc.db.select(pc.db.pairedDevices)..where((x) => x.deviceId.equals(pc.store.device!.deviceId))).getSingle()).key;
    final token = phone.ctl.server.token;
    final same = await SyncClient.sync(main, deviceId: pc.store.device!.deviceId, key: key, outbox: const [], have: token);
    expect(same.same, isTrue);
    expect(same.version, token);
    final full = await SyncClient.sync(main, deviceId: pc.store.device!.deviceId, key: key, outbox: const [], have: 'old.1');
    expect(full.same, isFalse);
    expect(full.book, isNotEmpty);

    // 4. A device renamed on the main reaches the others with the next sync.
    final pcId = pc.store.device!.deviceId;
    await (phone.db.update(phone.db.pairedDevices)..where((x) => x.deviceId.equals(pcId)))
        .write(const PairedDevicesCompanion(name: Value('Counter PC 2')));
    phone.ctl.server.changed();
    await pc.ctl.syncNow();
    await settle();
    expect(pc.store.pairedDevices.firstWhere((x) => x.deviceId == pcId).name, 'Counter PC 2');

    // 5. A second selling unit with its own price, set on a helper, reaches
    //    the main (docs R1b): a box of 10 covers for ₹140.
    await pc.db.saveItem(
      ItemsCompanion(id: Value(cover), name: const Value('Cover')),
      [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'box', toQty: di(10), toUnit: 'pcs')],
      prices: [ItemUnitPricesCompanion.insert(itemId: 0, unit: 'box', price: di(140))],
    );
    await settle();
    await pc.ctl.syncNow();
    await settle();
    expect(phone.store.unitPricesOf(cover), {'box': di(140)});
    expect(phone.store.converter(cover).toStock(one, Units.parse('box')), di(10));

    // 6. A bill parked on the helper (1.3 "Hold") stays there through a sync
    //    and never reaches the main.
    await pc.db.into(pc.db.heldBills).insert(HeldBillsCompanion.insert(heldAt: DateTime.now(), draft: '{"lines":[]}'));
    await settle();
    phone.ctl.server.changed();
    await pc.ctl.syncNow();
    await settle();
    expect(pc.ctl.lastError, isNull);
    expect(pc.store.heldBills.length, 1);
    expect(phone.store.heldBills, isEmpty);

    // 7. A bill with a bill discount made on a helper reaches the main with
    //    the same total (the discount was lost before 1.3).
    final off = cashBill(cover, 4)
      ..discount = di(10)
      ..discountPercent = true;
    off.paid[PayMode.cash] = pc.store.salesSvc.preview(off).total;
    final offId = await pc.store.salesSvc.post(off);
    await settle();
    final mine = await (pc.db.select(pc.db.sales)..where((x) => x.id.equals(offId))).getSingle();
    await pc.ctl.syncNow();
    await settle();
    expect(pc.ctl.lastProblems, isEmpty);
    final theirs = phone.store.sales.firstWhere((x) => x.invoiceNo == mine.invoiceNo);
    expect(theirs.total, mine.total);
    expect(theirs.taxable, mine.taxable);
    expect(theirs.total, di(54)); // 4 × ₹15 = ₹60, 10% off

    await pc.close();
    await phone.close();
    dir.deleteSync(recursive: true);
  });

  test('permanent ids filled on a helper do not flood its outbox (docs/08)', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_uid');
    final phone = Device('${dir.path}/phone.sqlite');
    final pc = Device('${dir.path}/pc.sqlite');
    await phone.start();
    await phone.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'),
    );
    for (final n in ['Cover', 'Charger', 'Cable']) {
      await phone.db.saveItem(
        ItemsCompanion.insert(name: n, kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(18)),
        const [],
      );
    }
    await phone.db.into(phone.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await settle();
    await pc.start();
    final o = await phone.ctl.newOffer();
    await pc.ctl.join(PairingOffer('127.0.0.1:${phone.ctl.server.port}', o.id, o.secret, o.business), name: 'PC', safetyCopy: false);
    await settle();
    // The same item has the same permanent id on both devices.
    String uidOf(Device dv, String name) => dv.store.items.firstWhere((i) => i.name == name).uid!;
    expect(uidOf(pc, 'Charger'), uidOf(phone, 'Charger'));

    // A helper book with ids missing (as right after the upgrade).
    await pc.db.syncTriggers(helper: false);
    await pc.db.customStatement('UPDATE items SET uid = NULL');
    await pc.db.syncTriggers(helper: true);
    final before = (await pc.store.sync.pending()).length;
    pc.ctl.dispose();
    pc.store.dispose();
    await pc.db.close();
    await pc.open();
    expect(pc.store.items.every((i) => i.uid != null), isTrue);
    expect((await pc.store.sync.pending()).length, before); // no fake edits
    await phone.close();
    pc.store.dispose();
    await pc.db.close();
    dir.deleteSync(recursive: true);
  });

  test('per-entry confirmation (docs/08 C): what the main holds back shows on the helper until fixed', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_held');
    final phone = Device('${dir.path}/phone.sqlite'); // main
    final pc = Device('${dir.path}/pc.sqlite'); // helper
    await phone.start();
    await phone.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'),
    );
    final cover = await phone.db.saveItem(
      ItemsCompanion.insert(name: 'Cover', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(5),
          standardCost: Value(di(10)), salePrice: Value(di(15))),
      const [],
    );
    await phone.db.into(phone.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await settle();
    await phone.store.stock.recordCount(cover, di(5));
    await settle();
    await pc.start();
    final o = await phone.ctl.newOffer();
    await pc.ctl.join(PairingOffer('127.0.0.1:${phone.ctl.server.port}', o.id, o.secret, o.business), name: 'PC', safetyCopy: false);
    await settle();

    // The main sells all 5; the helper, not yet synced, sells 2 more.
    await phone.store.salesSvc.post(cashBill(cover, 5));
    await pc.store.salesSvc.post(cashBill(cover, 2));
    await settle();
    await pc.ctl.syncNow();
    await settle(150);
    expect(pc.ctl.lastError, isNull);
    // Held on the main, and shown on the helper too.
    expect(phone.store.syncProblems, hasLength(1));
    expect(pc.store.syncProblems, hasLength(1));
    expect(pc.store.syncProblems.single.key, startsWith('held:'));
    expect(pc.store.syncProblems.single.docNo, 'INV-A/26-27/0001');
    expect(pc.store.syncProblems.single.error, contains('not enough Cover'));
    expect(await pc.store.sync.pending(), isEmpty); // the main has it: nothing to resend

    // Fixed on the main: the shelf is counted, Try again.
    await phone.store.stock.recordCount(cover, di(2));
    await settle();
    final retried = await phone.store.sync.retryProblems();
    expect(retried.problems, isEmpty);
    await settle(150);
    expect(phone.store.sales.where((x) => x.invoiceNo == 'INV-A/26-27/0001'), hasLength(1));
    // Made on (docs/08 D): the helper's bill says the helper, even taken in late;
    // the main's own bill says the main.
    final pcId = pc.store.device!.deviceId;
    final fromPc = phone.store.sales.firstWhere((x) => x.invoiceNo == 'INV-A/26-27/0001');
    final ownBill = phone.store.sales.firstWhere((x) => x.invoiceNo == 'INV/26-27/0001');
    expect(fromPc.madeOn, pcId);
    expect(ownBill.madeOn, phone.store.device!.deviceId);
    expect(phone.store.madeOnText(fromPc.madeOn), 'Made on PC');
    phone.ctl.server.changed();
    await pc.ctl.syncNow();
    await settle(150);
    expect(pc.store.syncProblems, isEmpty); // the notice is gone on the helper

    await pc.close();
    await phone.close();
    dir.deleteSync(recursive: true);
  });

  test('team across devices (docs/09): people reach the helper; a bill there says who made it on main', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_team');
    final phone = Device('${dir.path}/phone.sqlite'); // main
    final pc = Device('${dir.path}/pc.sqlite'); // helper
    await phone.start();
    await phone.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'),
    );
    final cover = await phone.db.saveItem(
      ItemsCompanion.insert(name: 'Cover', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(5),
          trackStock: const Value(false), salePrice: Value(di(15))),
      const [],
    );
    await phone.db.into(phone.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await phone.store.team.add(name: 'Aashish', role: Role.owner, pin: '7305');
    await phone.store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821');
    await settle();
    await pc.start();
    final o = await phone.ctl.newOffer();
    await pc.ctl.join(PairingOffer('127.0.0.1:${phone.ctl.server.port}', o.id, o.secret, o.business), name: 'PC', safetyCopy: false);
    await settle();

    // The team is on the helper too, with the same people and PINs.
    expect(pc.store.teamOn, isTrue);
    final ravi = pc.store.staff.firstWhere((x) => x.name == 'Ravi');
    expect(pc.store.team.checkPin(ravi, '4821'), isNull);
    pc.store.logIn(ravi);
    await pc.store.salesSvc.post(cashBill(cover, 2));
    await settle();
    await pc.ctl.syncNow();
    await settle(150);
    final onMain = phone.store.sales.single;
    // The helper knows the main by the name in the device list.
    final mainListed = phone.store.pairedDevices.firstWhere((d) => d.deviceId == phone.store.device!.deviceId).name;
    expect(pc.ctl.mainName, mainListed);
    expect(onMain.madeBy, ravi.uid);
    expect(onMain.madeOn, pc.store.device!.deviceId);

    await pc.close();
    await phone.close();
    dir.deleteSync(recursive: true);
  });

  test('a generic device name becomes the phone\'s model; a typed name stays', () async {
    addTearDown(() => SyncKeepAlive.model = null);
    final dir = Directory.systemTemp.createTempSync('rieki_names');
    final phone = Device('${dir.path}/phone.sqlite');
    final pc = Device('${dir.path}/pc.sqlite');
    await phone.start();
    await phone.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Om Mobiles', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'),
    );
    await phone.db.into(phone.db.proLicence).insert(
      ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3),
    );
    await settle();
    await pc.start();
    final o = await phone.ctl.newOffer();
    await pc.ctl.join(PairingOffer('127.0.0.1:${phone.ctl.server.port}', o.id, o.secret, o.business), name: 'Phone', safetyCopy: false);
    await settle();
    final id = pc.store.device!.deviceId;
    String nameOnMain() => phone.store.pairedDevices.firstWhere((d) => d.deviceId == id).name;
    expect(nameOnMain(), 'Phone');

    SyncKeepAlive.model = 'Pixel 6a'; // what this phone reports
    await pc.ctl.syncNow();
    await settle();
    expect(nameOnMain(), 'Pixel 6a');

    // The owner names it; the model never overwrites that.
    await (phone.db.update(phone.db.pairedDevices)..where((d) => d.deviceId.equals(id)))
        .write(const PairedDevicesCompanion(name: Value('Counter phone')));
    await settle();
    SyncKeepAlive.model = 'Pixel 7';
    await pc.ctl.syncNow();
    await settle();
    expect(nameOnMain(), 'Counter phone');
    expect(isGenericDeviceName('Main device'), isTrue);
    expect(isGenericDeviceName('Computer (debian)'), isFalse);

    await pc.close();
    await phone.close();
    dir.deleteSync(recursive: true);
  });
}
