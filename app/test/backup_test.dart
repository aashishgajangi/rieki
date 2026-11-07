import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/backup_service.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('rieki_bk'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('snapshot → inspect → open copy gives identical stock and values', () async {
    final db = AppDatabase(NativeDatabase(File('${dir.path}/live.sqlite')));
    await loadSampleBakery(db);
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'Nisargalahari',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
    final store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    final maida = store.items.firstWhere((i) => i.name == 'Maida').id;
    final p = PurchaseDraft()..date = DateTime(2026, 11, 1);
    p.lines
      ..clear()
      ..add(
        PurchaseLineDraft()
          ..itemId = maida
          ..qty = di(2)
          ..unit = 'bag'
          ..rate = di(1500)
          ..gstRate = di(5)
          ..expiry = DateTime(2027, 1, 1),
      );
    await store.stock.postPurchase(p);
    await store.stock.writeOff(maida, d('1.25'));
    await settle();
    final value = store.inventory.onHandValue('$maida');

    final copy = await BackupService(db).snapshotTo(File('${dir.path}/b.rieki'));
    final info = BackupService.inspect(copy, currentSchema: db.schemaVersion);
    expect(info.business, 'Nisargalahari');
    expect(info.purchases, 1);
    expect(info.items, store.items.length);

    final db2 = AppDatabase(NativeDatabase(copy));
    final store2 = RiekiStore(db2);
    while (!store2.ready) {
      await settle();
    }
    expect(store2.inventory.onHandValue('$maida'), value);
    expect(store2.inventory.onHand('$maida'), d('98.75'));
    store.dispose();
    store2.dispose();
    await db.close();
    await db2.close();
  });

  test('refuses non-Rieki, damaged and newer-version files', () async {
    final txt = File('${dir.path}/notes.txt')..writeAsStringSync('hello');
    expect(() => BackupService.inspect(txt, currentSchema: 8), throwsA(isA<BackupError>()));

    final other = sql.sqlite3.open('${dir.path}/other.sqlite')..execute('CREATE TABLE t(x)');
    other.close();
    expect(
      () => BackupService.inspect(File('${dir.path}/other.sqlite'), currentSchema: 8),
      throwsA(isA<BackupError>().having((e) => e.message, 'm', contains('Rieki data'))),
    );

    final db = AppDatabase(NativeDatabase(File('${dir.path}/n.sqlite')));
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'X',
        type: BusinessType.reseller,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'retail',
        gstin: const Value(null),
      ),
    );
    await db.customStatement('PRAGMA user_version = 99');
    await db.close();
    expect(
      () => BackupService.inspect(File('${dir.path}/n.sqlite'), currentSchema: 8),
      throwsA(isA<BackupError>().having((e) => e.message, 'm', contains('newer'))),
    );

    final half = File('${dir.path}/half.rieki')
      ..writeAsBytesSync(File('${dir.path}/n.sqlite').readAsBytesSync().sublist(0, 2048));
    expect(() => BackupService.inspect(half, currentSchema: 99), throwsA(anything));
  });
}
