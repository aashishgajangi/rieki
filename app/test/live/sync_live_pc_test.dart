@Tags(['live'])
library;

import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart';
import 'package:rieki/sync/sync_controller.dart';
import 'package:rieki_core/rieki_core.dart';

// Real Wi-Fi test, PC side (the main device). Run together with
// integration_test/sync_live_test.dart on a phone — see tool/sync_live_test.sh.
// Uses its own temporary book; the PC's Rieki data is not touched.
Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

class Device {
  final String path;
  late AppDatabase db;
  late RiekiStore store;
  late SyncController ctl;
  Device(this.path);
  Future<void> open() async {
    db = AppDatabase(NativeDatabase(File(path)));
    store = RiekiStore(db);
    while (!store.ready || store.device == null) {
      await settle(20);
    }
  }

  Future<void> start() async {
    await open();
    ctl = SyncController(store: () => store, swapBook: _swap, auto: false);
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
}

Future<void> waitFor(String what, bool Function() ok, {Duration max = const Duration(minutes: 6)}) async {
  final end = DateTime.now().add(max);
  while (!ok()) {
    if (DateTime.now().isAfter(end)) fail('Timed out waiting for: $what');
    await settle(250);
  }
  stdout.writeln('PC: $what ✓');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final offerFile = Platform.environment['OFFER_FILE'];

  test('PC as main: phone joins, bills, takes over; PC bills as helper', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_live_pc');
    final pc = Device('${dir.path}/pc.sqlite');
    await pc.start();
    await pc.db.saveBusiness(
      BusinessesCompanion.insert(name: 'Live Test Bakers', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    await pc.db.update(pc.db.thisDevice).write(const ThisDeviceCompanion(name: Value('Test PC')));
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
    final offer = await pc.ctl.newOffer();
    stdout.writeln('PC: serving at ${offer.address}');
    File(offerFile!).writeAsStringSync(offer.encode());

    Iterable<String> nos() => pc.store.sales.map((s) => s.invoiceNo);
    await waitFor('phone paired', () => pc.store.pairedDevices.length == 2);
    await waitFor('phone bill INV-A/…/0001 arrived', () => nos().any((n) => n.startsWith('INV-A/') && n.endsWith('/0001')));
    expect(pc.store.inventory.onHand('$ladoo'), di(47));
    await waitFor('phone took over as main', () => pc.store.device?.role == DeviceRole.helper);
    await settle(1500);

    final fy = financialYear(DateTime.now());
    await pc.store.salesSvc.post(
      SaleDraft()
        ..lines.add(SaleLineDraft()
          ..itemId = ladoo
          ..qty = di(2)
          ..unit = 'pcs'
          ..price = di(15)
          ..gstRate = di(5))
        ..paid[PayMode.cash] = di(30),
    );
    await pc.ctl.syncNow();
    await settle(500);
    expect(pc.ctl.lastError, isNull);
    expect(nos().toSet(), {'INV-A/$fy/0001', 'INV/$fy/0001'});
    expect(pc.store.inventory.onHand('$ladoo'), di(45));
    stdout.writeln('PC: synced as helper ✓ — book has ${nos().toList()}');
    pc.ctl.dispose();
  }, timeout: const Timeout(Duration(minutes: 15)));
}
