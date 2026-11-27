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
  DeviceRec(this.id, this.name, this.main);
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
}

/// In memory: tests, and nothing else.
class MemoryStore implements CloudStore {
  final _owner = <String, String>{};
  final _devices = <String, Map<String, (String hash, String name, bool main)>>{};
  final _books = <String, (int, Uint8List)>{};
  final _entries = <String, List<EntryRec>>{};
  final _changes = <String, int>{};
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
  Future<void> createBusiness(String businessId, String ownerUid) async => _owner.putIfAbsent(businessId, () => ownerUid);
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
    return DeviceRec(d, x.$2, x.$3);
  }

  @override
  Future<List<DeviceRec>> devices(String b) async => [for (final e in (_devices[b] ?? {}).entries) DeviceRec(e.key, e.value.$2, e.value.$3)];
  @override
  Future<int?> bookVersion(String b) async => _books[b]?.$1;
  @override
  Future<void> putBook(String b, int version, Uint8List sealed) async {
    _books[b] = (version, sealed);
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
      Sql.named('UPDATE devices SET last_seen = now() WHERE business_id = @b AND device_id = @d AND secret_hash = @h RETURNING name, main'),
      parameters: {'b': b, 'd': d, 'h': hashSecret(secret)},
    );
    return r.isEmpty ? null : DeviceRec(d, r.first[0] as String, r.first[1] as bool);
  }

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
}
