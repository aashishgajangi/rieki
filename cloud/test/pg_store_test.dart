// Runs only with a database: RIEKI_TEST_DB=host:port:name:user and
// RIEKI_TEST_DB_PASSWORD. Uses throwaway businesses named test-pg-… and
// deletes them afterwards.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:postgres/postgres.dart';
import 'package:rieki_cloud/server.dart';
import 'package:rieki_cloud/store.dart';
import 'package:test/test.dart';

void main() {
  final spec = Platform.environment['RIEKI_TEST_DB'];
  if (spec == null) {
    test('PgStore (needs RIEKI_TEST_DB)', () {}, skip: 'no test database given');
    return;
  }
  final p = spec.split(':');
  final endpoint = Endpoint(host: p[0], port: int.parse(p[1]), database: p[2], username: p[3], password: Platform.environment['RIEKI_TEST_DB_PASSWORD']);
  const settings = ConnectionSettings(sslMode: SslMode.disable);
  late Connection db, listener;
  late Directory data;
  late PgStore store;
  final b = 'test-pg-${Random().nextInt(1 << 30)}';

  setUpAll(() async {
    db = await Connection.open(endpoint, settings: settings);
    listener = await Connection.open(endpoint, settings: settings);
    await migrate(db);
    data = await Directory.systemTemp.createTemp('rieki-cloud-test');
    store = PgStore(db, listener, data);
  });

  tearDownAll(() async {
    await db.execute(Sql.named('DELETE FROM businesses WHERE id = @b'), parameters: {'b': b});
    await db.close();
    await listener.close();
    await data.delete(recursive: true);
  });

  test('business, devices, books, entries, wake-ups in PostgreSQL', () async {
    await store.createBusiness(b, 'owner-x');
    expect(await store.ownerOf(b), 'owner-x');
    expect(await store.businessesOf('owner-x'), contains(b));
    await store.putDevice(b, 'main-dev', 'main-secret-0123456789', 'PC', main: true);
    await store.putDevice(b, 'help-dev', 'help-secret-0123456789', 'Phone', main: false);
    expect((await store.checkDevice(b, 'main-dev', 'main-secret-0123456789'))!.main, isTrue);
    expect(await store.checkDevice(b, 'main-dev', 'wrong-secret-000000000'), isNull);
    expect((await store.devices(b)).length, 2);

    // A change wakes listeners through NOTIFY.
    final woke = store.changed.firstWhere((x) => x == b).timeout(const Duration(seconds: 5));
    final before = await store.changes(b);
    for (var v = 1; v <= 5; v++) {
      await store.putBook(b, v, Uint8List.fromList([v, v]));
    }
    expect(await woke, b);
    expect(await store.changes(b), before + 5);
    expect(await store.bookVersion(b), 5);
    expect(await store.book(b), [5, 5]);
    // Only the last 3 copies are kept.
    expect(Directory('${data.path}/$b').listSync().length, 3);

    await store.addEntries(b, 'help-dev', [('e1', Uint8List.fromList([1])), ('e2', Uint8List.fromList([2]))]);
    await store.addEntries(b, 'help-dev', [('e1', Uint8List.fromList([1]))]);
    final list = await store.newEntries(b);
    expect([for (final e in list) e.uid], ['e1', 'e2']);
    expect(await store.newEntries(b, after: list.last.seq), isEmpty);
    await store.ack(b, taken: [('help-dev', 'e1')], held: [('help-dev', 'e2', Uint8List.fromList([9]))]);
    final dec = await store.decided(b, 'help-dev');
    expect({for (final e in dec) e.uid: e.status}, {'e1': 'taken', 'e2': 'held'});
    expect(dec.last.note, [9]);
    await store.forget(b, 'help-dev', ['e1', 'e2']);
    expect(await store.decided(b, 'help-dev'), isEmpty);

    await store.setMain(b, 'help-dev');
    expect((await store.checkDevice(b, 'main-dev', 'main-secret-0123456789'))!.main, isFalse);
    expect((await store.checkDevice(b, 'help-dev', 'help-secret-0123456789'))!.main, isTrue);
    await store.removeDevice(b, 'help-dev');
    expect(await store.checkDevice(b, 'help-dev', 'help-secret-0123456789'), isNull);

    // Admin: counts, list, pause, log, delete.
    final o = await store.overview();
    expect(o.businesses, greaterThanOrEqualTo(1));
    expect(o.storedBytes, greaterThan(0));
    expect(o.databaseBytes, greaterThan(0));
    final row = (await store.adminBusinesses(search: b)).single;
    expect(row.devices, 1);
    expect(row.bookSize, 2);
    expect(row.lastSeen, isNotNull);
    expect((await store.adminDevices(b)).single.id, 'main-dev');
    expect((await store.adminBooks(b)).length, 3);
    expect(await store.adminWaiting(b), isEmpty);
    await store.setSuspended(b, true);
    expect((await store.checkDevice(b, 'main-dev', 'main-secret-0123456789'))!.suspended, isTrue);
    expect(await store.suspended(b), isTrue);
    await store.setSuspended(b, false);
    expect((await store.checkDevice(b, 'main-dev', 'main-secret-0123456789'))!.suspended, isFalse);
    await store.adminLog('test', b);
    expect((await store.adminLogRecent(limit: 1)).single.$2, 'test');
    await db.execute(Sql.named('DELETE FROM admin_log WHERE business_id = @b'), parameters: {'b': b});
    await store.deleteBusiness(b);
    expect(await store.ownerOf(b), isNull);
    expect(Directory('${data.path}/$b').existsSync(), isFalse);
  });
}
