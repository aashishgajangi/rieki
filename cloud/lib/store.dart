import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:postgres/postgres.dart';

/// What the cloud keeps (docs/10-cloud.md). Everything stored for a business
/// is sealed on its devices with the business key; the cloud sees only
/// routing data (ids, sequence numbers, sizes, times).
class DeviceRec {
  final String id;
  final String name;
  final bool main;

  /// The business is paused by the admin (its devices can't sync).
  final bool suspended;
  DeviceRec(this.id, this.name, this.main, {this.suspended = false});
  Map<String, Object?> toJson() => {'id': id, 'name': name, 'main': main};
}

class EntryRec {
  final int seq;
  final String fromDevice;
  final String uid;
  final Uint8List sealed;
  final String status; // new, taken, held
  final Uint8List? note; // sealed reason when held
  EntryRec(this.seq, this.fromDevice, this.uid, this.sealed, this.status, this.note);
}

String hashSecret(String secret) => base64.encode(sha256.convert(utf8.encode(secret)).bytes);

abstract class CloudStore {
  /// Owner's businesses (owner = Firebase uid).
  Future<List<String>> businessesOf(String ownerUid);
  Future<String?> ownerOf(String businessId);
  Future<void> createBusiness(String businessId, String ownerUid);

  Future<void> putDevice(String businessId, String deviceId, String secret, String name, {required bool main});
  Future<void> removeDevice(String businessId, String deviceId);
  /// The main device moved (hand-over): only [deviceId] may publish now.
  Future<void> setMain(String businessId, String deviceId);
  Future<DeviceRec?> checkDevice(String businessId, String deviceId, String secret);
  Future<bool> suspended(String businessId);
  Future<List<DeviceRec>> devices(String businessId);

  Future<int?> bookVersion(String businessId);
  Future<void> putBook(String businessId, int version, Uint8List sealed);
  Future<Uint8List?> book(String businessId);

  /// Stores new entries; an entry already here (same device + uid) is kept once.
  Future<void> addEntries(String businessId, String fromDevice, List<(String uid, Uint8List sealed)> entries);
  Future<List<EntryRec>> newEntries(String businessId, {int after = 0, int limit = 500});
  Future<void> ack(String businessId, {required List<(String device, String uid)> taken, required List<(String device, String uid, Uint8List note)> held});

  /// What the main decided for [device]'s entries (taken / held).
  Future<List<EntryRec>> decided(String businessId, String device);
  Future<void> forget(String businessId, String device, List<String> uids);

  /// Goes up with every change in the business; [changed] fires on it.
  Future<int> changes(String businessId);
  Stream<String> get changed;

  // ---- admin (cloud/lib/admin.dart): counts and routing data only ----
  Future<AdminOverview> overview();
  Future<List<AdminBusiness>> adminBusinesses({String search = ''});
  Future<List<AdminDevice>> adminDevices(String businessId);
  Future<List<(int version, int size, DateTime at)>> adminBooks(String businessId);
  Future<List<(String device, int count, DateTime oldest)>> adminWaiting(String businessId);
  Future<void> setSuspended(String businessId, bool suspended);

  /// Removes the business and everything the cloud keeps for it.
  Future<void> deleteBusiness(String businessId);
  Future<void> adminLog(String action, String businessId);
  Future<List<(DateTime at, String action, String business)>> adminLogRecent({int limit = 30});
}

class AdminOverview {
  final int businesses, activeDay, activeWeek, newWeek, devices, devicesHour, waiting, storedBytes;
  final int? databaseBytes;
  AdminOverview(this.businesses, this.activeDay, this.activeWeek, this.newWeek, this.devices, this.devicesHour, this.waiting, this.storedBytes, this.databaseBytes);
}

class AdminBusiness {
  final String id, owner;
  final DateTime created;
  final bool suspended;
  final int devices, waiting;
  final DateTime? lastSeen, mainSeen, bookAt, oldestWaiting;
  final int? bookSize;
  AdminBusiness(this.id, this.owner, this.created, this.suspended, this.devices, this.lastSeen, this.mainSeen, this.bookSize, this.bookAt, this.waiting, this.oldestWaiting);
}

class AdminDevice {
  final String id, name;
  final bool main;
  final DateTime? lastSeen;
  AdminDevice(this.id, this.name, this.main, this.lastSeen);
}

/// In memory: tests, and nothing else.
class MemoryStore implements CloudStore {
  final _owner = <String, String>{};
  final _devices = <String, Map<String, (String hash, String name, bool main)>>{};
  final _books = <String, (int, Uint8List)>{};
  final _entries = <String, List<EntryRec>>{};
  final _changes = <String, int>{};
  final _suspended = <String>{};
  final _created = <String, DateTime>{};
  final _seen = <String, Map<String, DateTime>>{};
  final _bookAt = <String, List<(int, int, DateTime)>>{};
  final _log = <(DateTime, String, String)>[];
  final _ch = StreamController<String>.broadcast();
  int _seq = 0;

  void _bump(String b) {
    _changes[b] = (_changes[b] ?? 0) + 1;
    _ch.add(b);
  }

  @override
  Future<List<String>> businessesOf(String ownerUid) async => [for (final e in _owner.entries) if (e.value == ownerUid) e.key];
  @override
  Future<String?> ownerOf(String businessId) async => _owner[businessId];
  @override
  Future<void> createBusiness(String businessId, String ownerUid) async {
    _owner.putIfAbsent(businessId, () => ownerUid);
    _created.putIfAbsent(businessId, DateTime.now);
  }
  @override
  Future<void> putDevice(String b, String d, String secret, String name, {required bool main}) async {
    final m = _devices[b] ??= {};
    if (main) m.updateAll((k, v) => (v.$1, v.$2, false));
    m[d] = (hashSecret(secret), name, main);
    _bump(b);
  }

  @override
  Future<void> removeDevice(String b, String d) async {
    _devices[b]?.remove(d);
    _bump(b);
  }

  @override
  Future<void> setMain(String b, String d) async {
    final m = _devices[b];
    if (m == null || !m.containsKey(d)) return;
    m.updateAll((k, v) => (v.$1, v.$2, k == d));
    _bump(b);
  }

  @override
  Future<DeviceRec?> checkDevice(String b, String d, String secret) async {
    final x = _devices[b]?[d];
    if (x == null || x.$1 != hashSecret(secret)) return null;
    (_seen[b] ??= {})[d] = DateTime.now();
    return DeviceRec(d, x.$2, x.$3, suspended: _suspended.contains(b));
  }

  @override
  Future<bool> suspended(String b) async => _suspended.contains(b);

  @override
  Future<List<DeviceRec>> devices(String b) async => [for (final e in (_devices[b] ?? {}).entries) DeviceRec(e.key, e.value.$2, e.value.$3)];
  @override
  Future<int?> bookVersion(String b) async => _books[b]?.$1;
  @override
  Future<void> putBook(String b, int version, Uint8List sealed) async {
    _books[b] = (version, sealed);
    final l = _bookAt[b] ??= [];
    l.insert(0, (version, sealed.length, DateTime.now()));
    if (l.length > 3) l.removeLast();
    _bump(b);
  }

  @override
  Future<Uint8List?> book(String b) async => _books[b]?.$2;
  @override
  Future<void> addEntries(String b, String from, List<(String, Uint8List)> entries) async {
    final list = _entries[b] ??= [];
    for (final (uid, sealed) in entries) {
      if (list.any((e) => e.fromDevice == from && e.uid == uid)) continue;
      list.add(EntryRec(++_seq, from, uid, sealed, 'new', null));
    }
    _bump(b);
  }

  @override
  Future<List<EntryRec>> newEntries(String b, {int after = 0, int limit = 500}) async =>
      [for (final e in _entries[b] ?? <EntryRec>[]) if (e.status == 'new' && e.seq > after) e].take(limit).toList();
  @override
  Future<void> ack(String b, {required List<(String, String)> taken, required List<(String, String, Uint8List)> held}) async {
    final list = _entries[b] ?? [];
    EntryRec? find(String d, String u) => list.where((e) => e.fromDevice == d && e.uid == u).firstOrNull;
    for (final (d, u) in taken) {
      final e = find(d, u);
      if (e != null) list[list.indexOf(e)] = EntryRec(e.seq, d, u, e.sealed, 'taken', null);
    }
    for (final (d, u, note) in held) {
      final e = find(d, u);
      if (e != null) list[list.indexOf(e)] = EntryRec(e.seq, d, u, e.sealed, 'held', note);
    }
    _bump(b);
  }

  @override
  Future<List<EntryRec>> decided(String b, String d) async =>
      [for (final e in _entries[b] ?? <EntryRec>[]) if (e.fromDevice == d && e.status != 'new') e];
  @override
  Future<void> forget(String b, String d, List<String> uids) async {
    _entries[b]?.removeWhere((e) => e.fromDevice == d && uids.contains(e.uid) && e.status != 'new');
  }

  @override
  Future<int> changes(String b) async => _changes[b] ?? 0;
  @override
  Stream<String> get changed => _ch.stream;

  @override
  Future<AdminOverview> overview() async {
    final now = DateTime.now();
    bool within(DateTime? t, Duration d) => t != null && now.difference(t) < d;
    DateTime? last(String b) => (_seen[b]?.values.toList() ?? <DateTime>[]).fold<DateTime?>(null, (a, t) => a == null || t.isAfter(a) ? t : a);
    return AdminOverview(
      _owner.length,
      _owner.keys.where((b) => within(last(b), const Duration(days: 1))).length,
      _owner.keys.where((b) => within(last(b), const Duration(days: 7))).length,
      _created.values.where((t) => within(t, const Duration(days: 7))).length,
      _devices.values.fold(0, (a, m) => a + m.length),
      _seen.values.fold(0, (a, m) => a + m.values.where((t) => within(t, const Duration(hours: 1))).length),
      _entries.values.fold(0, (a, l) => a + l.where((e) => e.status == 'new').length),
      _bookAt.values.fold(0, (a, l) => a + l.fold(0, (x, k) => x + k.$2)),
      null,
    );
  }

  @override
  Future<List<AdminBusiness>> adminBusinesses({String search = ''}) async => [
    for (final b in _owner.keys)
      if (search.isEmpty || b.toLowerCase().contains(search.toLowerCase()) || _owner[b] == search)
        AdminBusiness(
          b,
          _owner[b]!,
          _created[b] ?? DateTime.now(),
          _suspended.contains(b),
          _devices[b]?.length ?? 0,
          (_seen[b]?.values.toList() ?? <DateTime>[]).fold<DateTime?>(null, (a, t) => a == null || t.isAfter(a) ? t : a),
          [for (final e in (_devices[b] ?? {}).entries) if (e.value.$3) _seen[b]?[e.key]].whereType<DateTime>().firstOrNull,
          _bookAt[b]?.firstOrNull?.$2,
          _bookAt[b]?.firstOrNull?.$3,
          (_entries[b] ?? []).where((e) => e.status == 'new').length,
          null,
        ),
  ];

  @override
  Future<List<AdminDevice>> adminDevices(String b) async => [
    for (final e in (_devices[b] ?? {}).entries) AdminDevice(e.key, e.value.$2, e.value.$3, _seen[b]?[e.key]),
  ];

  @override
  Future<List<(int, int, DateTime)>> adminBooks(String b) async => [...?_bookAt[b]];

  @override
  Future<List<(String, int, DateTime)>> adminWaiting(String b) async {
    final by = <String, int>{};
    for (final e in (_entries[b] ?? []).where((e) => e.status == 'new')) {
      by[e.fromDevice] = (by[e.fromDevice] ?? 0) + 1;
    }
    return [for (final x in by.entries) (x.key, x.value, DateTime.now())];
  }

  @override
  Future<void> setSuspended(String b, bool s) async {
    s ? _suspended.add(b) : _suspended.remove(b);
    _bump(b);
  }

  @override
  Future<void> deleteBusiness(String b) async {
    for (final m in [_owner, _devices, _books, _entries, _changes, _created, _seen, _bookAt]) {
      m.remove(b);
    }
    _suspended.remove(b);
    _ch.add(b);
  }

  @override
  Future<void> adminLog(String action, String b) async => _log.insert(0, (DateTime.now(), action, b));

  @override
  Future<List<(DateTime, String, String)>> adminLogRecent({int limit = 30}) async => _log.take(limit).toList();

}

/// PostgreSQL + a folder for the sealed books (object storage from stage 1).
/// Wake-ups go through LISTEN/NOTIFY, so several app servers can share it.
class PgStore implements CloudStore {
  final Connection db;
  final Connection listener;
  final Directory data;
  final _ch = StreamController<String>.broadcast();
  PgStore(this.db, this.listener, this.data) {
    listener.channels['rieki_change'].listen((n) => _ch.add(n));
  }

  Future<void> _bump(String b) async {
    await db.execute(Sql.named('UPDATE businesses SET changes = changes + 1 WHERE id = @b'), parameters: {'b': b});
    await db.execute(Sql.named("SELECT pg_notify('rieki_change', @b)"), parameters: {'b': b});
  }

  @override
  Future<List<String>> businessesOf(String ownerUid) async => [
        for (final r in await db.execute(Sql.named('SELECT id FROM businesses WHERE owner_uid = @o ORDER BY created_at'), parameters: {'o': ownerUid}))
          r[0] as String,
      ];
  @override
  Future<String?> ownerOf(String b) async {
    final r = await db.execute(Sql.named('SELECT owner_uid FROM businesses WHERE id = @b'), parameters: {'b': b});
    return r.isEmpty ? null : r.first[0] as String;
  }

  @override
  Future<void> createBusiness(String b, String owner) async => db.execute(
        Sql.named('INSERT INTO businesses (id, owner_uid) VALUES (@b, @o) ON CONFLICT (id) DO NOTHING'),
        parameters: {'b': b, 'o': owner},
      );
  @override
  Future<void> putDevice(String b, String d, String secret, String name, {required bool main}) async {
    await db.execute(
      Sql.named('''INSERT INTO devices (business_id, device_id, secret_hash, name, main) VALUES (@b, @d, @h, @n, @m)
        ON CONFLICT (business_id, device_id) DO UPDATE SET secret_hash = @h, name = @n, main = @m'''),
      parameters: {'b': b, 'd': d, 'h': hashSecret(secret), 'n': name, 'm': main},
    );
    if (main) {
      await db.execute(Sql.named('UPDATE devices SET main = false WHERE business_id = @b AND device_id <> @d'), parameters: {'b': b, 'd': d});
    }
    await _bump(b);
  }

  @override
  Future<void> removeDevice(String b, String d) async {
    await db.execute(Sql.named('DELETE FROM devices WHERE business_id = @b AND device_id = @d'), parameters: {'b': b, 'd': d});
    await _bump(b);
  }

  @override
  Future<void> setMain(String b, String d) async {
    await db.execute(Sql.named('UPDATE devices SET main = (device_id = @d) WHERE business_id = @b'), parameters: {'b': b, 'd': d});
    await _bump(b);
  }

  @override
  Future<DeviceRec?> checkDevice(String b, String d, String secret) async {
    final r = await db.execute(
      Sql.named('''UPDATE devices d SET last_seen = now() FROM businesses b
        WHERE b.id = d.business_id AND d.business_id = @b AND d.device_id = @d AND d.secret_hash = @h
        RETURNING d.name, d.main, b.suspended'''),
      parameters: {'b': b, 'd': d, 'h': hashSecret(secret)},
    );
    return r.isEmpty ? null : DeviceRec(d, r.first[0] as String, r.first[1] as bool, suspended: r.first[2] as bool);
  }

  @override
  Future<bool> suspended(String b) async =>
      (await db.execute(Sql.named('SELECT suspended FROM businesses WHERE id = @b'), parameters: {'b': b})).firstOrNull?[0] == true;

  @override
  Future<List<DeviceRec>> devices(String b) async => [
        for (final r in await db.execute(Sql.named('SELECT device_id, name, main FROM devices WHERE business_id = @b'), parameters: {'b': b}))
          DeviceRec(r[0] as String, r[1] as String, r[2] as bool),
      ];

  File _bookFile(String b, int v) => File('${data.path}/$b/$v.book');

  @override
  Future<int?> bookVersion(String b) async {
    final r = await db.execute(Sql.named('SELECT max(version) FROM books WHERE business_id = @b'), parameters: {'b': b});
    return r.first[0] as int?;
  }

  @override
  Future<void> putBook(String b, int version, Uint8List sealed) async {
    final f = _bookFile(b, version);
    await f.parent.create(recursive: true);
    await f.writeAsBytes(sealed, flush: true);
    await db.execute(
      Sql.named('INSERT INTO books (business_id, version, size) VALUES (@b, @v, @s) ON CONFLICT DO NOTHING'),
      parameters: {'b': b, 'v': version, 's': sealed.length},
    );
    // Keep the last 3 copies.
    final old = await db.execute(
      Sql.named('DELETE FROM books WHERE business_id = @b AND version NOT IN (SELECT version FROM books WHERE business_id = @b ORDER BY version DESC LIMIT 3) RETURNING version'),
      parameters: {'b': b},
    );
    for (final r in old) {
      final f = _bookFile(b, r[0] as int);
      if (f.existsSync()) await f.delete();
    }
    await _bump(b);
  }

  @override
  Future<Uint8List?> book(String b) async {
    final v = await bookVersion(b);
    if (v == null) return null;
    final f = _bookFile(b, v);
    return f.existsSync() ? f.readAsBytes() : null;
  }

  @override
  Future<void> addEntries(String b, String from, List<(String, Uint8List)> entries) async {
    await db.runTx((tx) async {
      for (final (uid, sealed) in entries) {
        await tx.execute(
          Sql.named('INSERT INTO entries (business_id, from_device, uid, sealed) VALUES (@b, @d, @u, @s) ON CONFLICT DO NOTHING'),
          parameters: {'b': b, 'd': from, 'u': uid, 's': sealed},
        );
      }
    });
    await _bump(b);
  }

  EntryRec _entry(ResultRow r) => EntryRec(
        r[0] as int,
        r[1] as String,
        r[2] as String,
        Uint8List.fromList(r[3] as List<int>),
        r[4] as String,
        r[5] == null ? null : Uint8List.fromList(r[5] as List<int>),
      );

  @override
  Future<List<EntryRec>> newEntries(String b, {int after = 0, int limit = 500}) async => [
        for (final r in await db.execute(
          Sql.named("SELECT seq, from_device, uid, sealed, status, note FROM entries WHERE business_id = @b AND status = 'new' AND seq > @a ORDER BY seq LIMIT @l"),
          parameters: {'b': b, 'a': after, 'l': limit},
        ))
          _entry(r),
      ];

  @override
  Future<void> ack(String b, {required List<(String, String)> taken, required List<(String, String, Uint8List)> held}) async {
    await db.runTx((tx) async {
      for (final (d, u) in taken) {
        await tx.execute(
          Sql.named("UPDATE entries SET status = 'taken', note = NULL WHERE business_id = @b AND from_device = @d AND uid = @u"),
          parameters: {'b': b, 'd': d, 'u': u},
        );
      }
      for (final (d, u, note) in held) {
        await tx.execute(
          Sql.named("UPDATE entries SET status = 'held', note = @n WHERE business_id = @b AND from_device = @d AND uid = @u"),
          parameters: {'b': b, 'd': d, 'u': u, 'n': note},
        );
      }
    });
    await _bump(b);
  }

  @override
  Future<List<EntryRec>> decided(String b, String d) async => [
        for (final r in await db.execute(
          Sql.named("SELECT seq, from_device, uid, sealed, status, note FROM entries WHERE business_id = @b AND from_device = @d AND status <> 'new' ORDER BY seq"),
          parameters: {'b': b, 'd': d},
        ))
          _entry(r),
      ];

  @override
  Future<void> forget(String b, String d, List<String> uids) async {
    if (uids.isEmpty) return;
    await db.execute(
      Sql.named("DELETE FROM entries WHERE business_id = @b AND from_device = @d AND status <> 'new' AND uid = ANY(@u)"),
      parameters: {'b': b, 'd': d, 'u': TypedValue(Type.textArray, uids)},
    );
  }

  @override
  Future<int> changes(String b) async {
    final r = await db.execute(Sql.named('SELECT changes FROM businesses WHERE id = @b'), parameters: {'b': b});
    return r.isEmpty ? 0 : (r.first[0] as int);
  }

  @override
  Stream<String> get changed => _ch.stream;

  @override
  Future<AdminOverview> overview() async {
    final r = (await db.execute('''SELECT
      (SELECT count(*) FROM businesses),
      (SELECT count(DISTINCT business_id) FROM devices WHERE last_seen > now() - interval '1 day'),
      (SELECT count(DISTINCT business_id) FROM devices WHERE last_seen > now() - interval '7 days'),
      (SELECT count(*) FROM businesses WHERE created_at > now() - interval '7 days'),
      (SELECT count(*) FROM devices),
      (SELECT count(*) FROM devices WHERE last_seen > now() - interval '1 hour'),
      (SELECT count(*) FROM entries WHERE status = 'new'),
      (SELECT coalesce(sum(size), 0) FROM books),
      (SELECT pg_database_size(current_database()))''')).first;
    int n(int i) => (r[i] as num).toInt();
    return AdminOverview(n(0), n(1), n(2), n(3), n(4), n(5), n(6), n(7), n(8));
  }

  @override
  Future<List<AdminBusiness>> adminBusinesses({String search = ''}) async => [
    for (final r in await db.execute(
      Sql.named('''SELECT b.id, b.owner_uid, b.created_at, b.suspended,
        (SELECT count(*) FROM devices d WHERE d.business_id = b.id),
        (SELECT max(last_seen) FROM devices d WHERE d.business_id = b.id),
        (SELECT max(last_seen) FROM devices d WHERE d.business_id = b.id AND d.main),
        (SELECT size FROM books k WHERE k.business_id = b.id ORDER BY version DESC LIMIT 1),
        (SELECT at FROM books k WHERE k.business_id = b.id ORDER BY version DESC LIMIT 1),
        (SELECT count(*) FROM entries e WHERE e.business_id = b.id AND e.status = 'new'),
        (SELECT min(at) FROM entries e WHERE e.business_id = b.id AND e.status = 'new')
      FROM businesses b
      WHERE @q = '' OR b.id ILIKE @like OR b.owner_uid = @q
      ORDER BY 6 DESC NULLS LAST LIMIT 500'''),
      parameters: {'q': search, 'like': '%$search%'},
    ))
      AdminBusiness(
        r[0] as String,
        r[1] as String,
        r[2] as DateTime,
        r[3] as bool,
        (r[4] as num).toInt(),
        r[5] as DateTime?,
        r[6] as DateTime?,
        (r[7] as num?)?.toInt(),
        r[8] as DateTime?,
        (r[9] as num).toInt(),
        r[10] as DateTime?,
      ),
  ];

  @override
  Future<List<AdminDevice>> adminDevices(String b) async => [
    for (final r in await db.execute(
      Sql.named('SELECT device_id, name, main, last_seen FROM devices WHERE business_id = @b ORDER BY main DESC, name'),
      parameters: {'b': b},
    ))
      AdminDevice(r[0] as String, r[1] as String, r[2] as bool, r[3] as DateTime?),
  ];

  @override
  Future<List<(int, int, DateTime)>> adminBooks(String b) async => [
    for (final r in await db.execute(
      Sql.named('SELECT version, size, at FROM books WHERE business_id = @b ORDER BY version DESC'),
      parameters: {'b': b},
    ))
      ((r[0] as num).toInt(), (r[1] as num).toInt(), r[2] as DateTime),
  ];

  @override
  Future<List<(String, int, DateTime)>> adminWaiting(String b) async => [
    for (final r in await db.execute(
      Sql.named("SELECT from_device, count(*), min(at) FROM entries WHERE business_id = @b AND status = 'new' GROUP BY 1 ORDER BY 1"),
      parameters: {'b': b},
    ))
      (r[0] as String, (r[1] as num).toInt(), r[2] as DateTime),
  ];

  @override
  Future<void> setSuspended(String b, bool s) async {
    await db.execute(Sql.named('UPDATE businesses SET suspended = @s WHERE id = @b'), parameters: {'b': b, 's': s});
    await _bump(b); // waiting devices hear of it at once
  }

  @override
  Future<void> deleteBusiness(String b) async {
    await db.execute(Sql.named('DELETE FROM businesses WHERE id = @b'), parameters: {'b': b}); // devices, books, entries go with it
    final dir = Directory('${data.path}/$b');
    if (b.isNotEmpty && !b.contains('/') && !b.contains('.') && dir.existsSync()) await dir.delete(recursive: true);
    await db.execute(Sql.named("SELECT pg_notify('rieki_change', @b)"), parameters: {'b': b});
  }

  @override
  Future<void> adminLog(String action, String b) async =>
      db.execute(Sql.named('INSERT INTO admin_log (action, business_id) VALUES (@a, @b)'), parameters: {'a': action, 'b': b});

  @override
  Future<List<(DateTime, String, String)>> adminLogRecent({int limit = 30}) async => [
    for (final r in await db.execute(Sql.named('SELECT at, action, business_id FROM admin_log ORDER BY id DESC LIMIT @l'), parameters: {'l': limit}))
      (r[0] as DateTime, r[1] as String, r[2] as String),
  ];

}
