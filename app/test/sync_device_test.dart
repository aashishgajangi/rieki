import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

// Wi-Fi sync step 1 (docs/07-sync-design.md): device identity, outbox,
// per-device bill series.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

Future<void> business(AppDatabase db) => db.saveBusiness(
  BusinessesCompanion.insert(
    name: 'N',
    type: BusinessType.manufacturer,
    gstScheme: GstScheme.regular,
    stateCode: '27',
    packId: 'food',
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('v16 → v17: data kept, device gets an id, empty outbox', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_mig17');
    final file = File('${dir.path}/r.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    await business(db);
    await db.saveItem(
      ItemsCompanion.insert(name: 'Maida', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: zero),
      const [],
    );
    await db.customStatement('DROP TABLE this_device');
    await db.customStatement('DROP TABLE outbox');
    await db.customStatement('PRAGMA user_version = 16');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final items = await db.select(db.items).get();
    expect(items.single.name, 'Maida');
    final dev = await db.ensureDevice();
    expect(dev.deviceId, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(dev.role, DeviceRole.main);
    expect(dev.seriesCode, '');
    expect(await db.select(db.outbox).get(), isEmpty);
    // Same id on the next open.
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    expect((await db.ensureDevice()).deviceId, dev.deviceId);
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('two installations get different ids', () async {
    final a = AppDatabase(NativeDatabase.memory());
    final b = AppDatabase(NativeDatabase.memory());
    expect((await a.ensureDevice()).deviceId, isNot((await b.ensureDevice()).deviceId));
    await a.close();
    await b.close();
  });

  test('a helper numbers bills in its own series; main keeps INV', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await business(db);
    final ladoo = await db.saveItem(
      ItemsCompanion.insert(
        name: 'Ladoo',
        kind: ItemKind.manufactured,
        stockUnit: 'pcs',
        tracking: Tracking.batch,
        gstRate: di(5),
        standardCost: Value(di(10)),
        salePrice: Value(di(15)),
      ),
      const [],
    );
    final store = RiekiStore(db);
    while (!store.ready || store.device == null) {
      await settle();
    }
    await store.stock.recordCount(ladoo, di(10));
    await settle();

    SaleDraft bill() => SaleDraft()
      ..date = DateTime(2026, 11, 9)
      ..lines.add(SaleLineDraft()
        ..itemId = ladoo
        ..qty = one
        ..unit = 'pcs'
        ..price = di(15))
      ..paid[PayMode.cash] = di(15);

    await store.salesSvc.post(bill());
    await (db.update(db.thisDevice)).write(
      const ThisDeviceCompanion(role: Value(DeviceRole.helper), seriesCode: Value('A')),
    );
    await settle();
    expect(store.seriesCode, 'A');
    expect(store.salesSvc.nextInvoiceNo(DateTime(2026, 11, 9)), 'INV-A/26-27/0001');
    await store.salesSvc.post(bill());
    await store.salesSvc.post(bill());
    await settle();
    expect(store.sales.map((s) => s.invoiceNo), unorderedEquals(['INV/26-27/0001', 'INV-A/26-27/0001', 'INV-A/26-27/0002']));
    expect(store.returns.prefix, 'CN-A');
    expect(store.purchaseReturns.prefix, 'DN-A');
    store.dispose();
    await db.close();
  });
}
