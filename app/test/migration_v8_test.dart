import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki_core/rieki_core.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('v7 → v8: old bills keep their channel (swiggy → Online, dealer → Dealer / wholesale)', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_mig');
    final file = File('${dir.path}/r.sqlite');

    // 1. Build a database with bills, then strip it back to the v7 shape.
    var db = AppDatabase(NativeDatabase(file));
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'N',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
    for (final (no, ch) in [('INV/26-27/0001', SaleChannel.swiggy), ('INV/26-27/0002', SaleChannel.dealer)]) {
      await db
          .into(db.sales)
          .insert(
            SalesCompanion.insert(
              invoiceNo: no,
              date: DateTime(2026, 11, 5),
              placeOfSupply: '27',
              interState: false,
              channel: ch,
              taxable: di(100),
              cgst: zero,
              sgst: zero,
              igst: zero,
              roundOff: zero,
              total: di(100),
              costOfGoods: di(60),
              customerName: const Value('Walk-in customer'),
            ),
          );
    }
    await db.customStatement('ALTER TABLE sales DROP COLUMN channel_name');
    await db.customStatement('ALTER TABLE sales DROP COLUMN commission');
    await db.customStatement('DROP TABLE sales_channels');
    await db.customStatement('PRAGMA user_version = 7');
    await db.close();

    // 2. Reopen with current code → migration runs.
    db = AppDatabase(NativeDatabase(file));
    final sales = await (db.select(db.sales)..orderBy([(s) => OrderingTerm.asc(s.id)])).get();
    expect(sales.map((s) => s.channelName), ['Online', 'Dealer / wholesale']);
    expect(sales.every((s) => s.commission == zero), isTrue);
    expect((await db.select(db.salesChannels).get()).length, 4);
    await db.close();
    dir.deleteSync(recursive: true);
  });
}
