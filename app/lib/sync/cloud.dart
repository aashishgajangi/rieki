import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:pointycastle/export.dart' show SHA256Digest;
import 'package:sqlite3/sqlite3.dart' as sq;

import '../data/db.dart';
import '../data/store.dart';
import 'link.dart';
import 'seal.dart';

/// Cloud sync (docs/10-cloud.md): an extra path next to Wi-Fi sync, only for
/// a business that turned it on. The cloud is a mailbox: helpers leave their
/// entries there for the main device, the main leaves its book there for the
/// helpers. Everything is sealed with the business key before it leaves the
/// device; the key never goes to the server (it travels inside the sealed
/// Wi-Fi sync, and the owner keeps it as the recovery code).
const cloudAddress = 'https://cloud.rieki.app';

class CloudError implements Exception {
  final String message;
  final int status;
  CloudError(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

// ---------------------------------------------------------------------------
// Recovery code: the business key (32 bytes) + 2 check bytes, written in 11
// groups of 5 letters/digits (no I, L, O, U — they read as 1, 1, 0, V).
// ---------------------------------------------------------------------------

Uint8List _sha(Uint8List b) => SHA256Digest().process(b);

const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

String recoveryCode(Uint8List key) {
  final bytes = [...key, ..._sha(key).take(2)];
  var bits = BigInt.zero;
  for (final b in bytes) {
    bits = (bits << 8) | BigInt.from(b);
  }
  final n = (bytes.length * 8 + 4) ~/ 5; // 55
  bits = bits << (n * 5 - bytes.length * 8);
  final chars = List.filled(n, '');
  for (var i = n - 1; i >= 0; i--) {
    chars[i] = _alphabet[(bits & BigInt.from(31)).toInt()];
    bits = bits >> 5;
  }
  final s = chars.join();
  return [for (var i = 0; i < s.length; i += 5) s.substring(i, min(i + 5, s.length))].join('-');
}

/// The business key from a recovery code, or null when it was mistyped.
Uint8List? keyFromRecoveryCode(String code) {
  final clean = code
      .toUpperCase()
      .replaceAll(RegExp(r'[\s-]'), '')
      .replaceAll('O', '0')
      .replaceAll(RegExp('[IL]'), '1')
      .replaceAll('U', 'V');
  if (clean.length != 55) return null;
  var bits = BigInt.zero;
  for (final c in clean.split('')) {
    final v = _alphabet.indexOf(c);
    if (v < 0) return null;
    bits = (bits << 5) | BigInt.from(v);
  }
  bits = bits >> (55 * 5 - 34 * 8);
  final bytes = Uint8List(34);
  for (var i = 33; i >= 0; i--) {
    bytes[i] = (bits & BigInt.from(255)).toInt();
    bits = bits >> 8;
  }
  final key = Uint8List.fromList(bytes.sublist(0, 32));
  final check = _sha(key);
  if (bytes[32] != check[0] || bytes[33] != check[1]) return null;
  return key;
}

String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
Uint8List _unb64(String s) => base64Url.decode(base64Url.normalize(s));

/// A random id the server accepts (letters, digits, - and _).
String cloudId([int bytes = 12]) => _b64(randomBytes(bytes));

// ---------------------------------------------------------------------------
// What this device keeps about the cloud: a small file next to the company's
// book (`<book>.cloud`), never inside the book.
// ---------------------------------------------------------------------------

class CloudState {
  final String business;
  final Uint8List key;
  final String device;
  final String secret;

  /// Main: the last book version it published. Helper: the last it took in.
  int book;

  /// The business's change count last seen (`/v1/wait`).
  int changes;

  /// Main: the secret given to each joined device (device id → secret).
  final Map<String, String> secrets;

  /// When the last cloud copy was made (main) or taken in (helper).
  DateTime? lastCopy;

  /// Main: the book changed since the last copy.
  bool dirty;

  CloudState({
    required this.business,
    required this.key,
    required this.device,
    required this.secret,
    this.book = 0,
    this.changes = -1,
    Map<String, String>? secrets,
    this.lastCopy,
    this.dirty = false,
  }) : secrets = secrets ?? {};

  Map<String, Object?> toJson() => {
    'v': 1,
    'business': business,
    'key': _b64(key),
    'device': device,
    'secret': secret,
    'book': book,
    'changes': changes,
    'secrets': secrets,
    'lastCopy': lastCopy?.toIso8601String(),
    'dirty': dirty,
  };

  static CloudState? fromJson(Map<String, Object?> j) {
    try {
      return CloudState(
        business: j['business'] as String,
        key: _unb64(j['key'] as String),
        device: j['device'] as String,
        secret: j['secret'] as String,
        book: j['book'] as int? ?? 0,
        changes: j['changes'] as int? ?? -1,
        secrets: (j['secrets'] as Map?)?.cast<String, String>(),
        lastCopy: DateTime.tryParse(j['lastCopy'] as String? ?? ''),
        dirty: j['dirty'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<CloudState?> load(File f) async {
    if (!f.existsSync()) return null;
    try {
      return fromJson(jsonDecode(await f.readAsString()) as Map<String, Object?>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(File f) async {
    final tmp = File('${f.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
    await tmp.writeAsString(jsonEncode(toJson()), flush: true);
    await tmp.rename(f.path);
  }
}

// ---------------------------------------------------------------------------
// The server's API (cloud/lib/api.dart), over HTTPS to cloud.rieki.app only.
// ---------------------------------------------------------------------------

class CloudReply {
  final int status;
  final Map<String, String> headers;
  final Uint8List body;
  CloudReply(this.status, this.headers, this.body);
  Object? get json => jsonDecode(utf8.decode(body));
}

class CloudClient {
  final Uri base;
  CloudClient([Uri? base]) : base = base ?? Uri.parse(cloudAddress);

  Future<CloudReply> send(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    Object? json,
    List<int>? bytes,
    Duration timeout = const Duration(minutes: 2),
  }) async {
    final c = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..findProxy = (_) => 'DIRECT';
    try {
      final uri = base.replace(path: path, queryParameters: query.isEmpty ? null : query);
      final req = await c.openUrl(method, uri).timeout(timeout);
      headers.forEach(req.headers.set);
      if (json != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(json)));
      } else if (bytes != null) {
        req.headers.contentType = ContentType.binary;
        req.add(bytes);
      }
      final res = await req.close().timeout(timeout);
      final body = await res.fold<BytesBuilder>(BytesBuilder(copy: false), (b, c) => b..add(c)).timeout(timeout);
      final h = <String, String>{};
      res.headers.forEach((k, v) => h[k] = v.join(','));
      final reply = CloudReply(res.statusCode, h, body.takeBytes());
      if (reply.status >= 400 && reply.status != 404) {
        String why;
        try {
          why = (reply.json as Map)['error'] as String;
        } catch (_) {
          why = 'HTTP ${reply.status}';
        }
        throw CloudError(_friendly(reply.status, why), reply.status);
      }
      return reply;
    } on SocketException {
      throw CloudError('No internet connection to the Rieki cloud.');
    } on HandshakeException {
      throw CloudError('Could not open a safe connection to the Rieki cloud.');
    } on TimeoutException {
      throw CloudError('The Rieki cloud did not answer in time.');
    } finally {
      c.close(force: true);
    }
  }

  static String _friendly(int status, String why) => switch (status) {
    401 when why == 'unknown device' => 'The cloud does not know this device any more. Sync once on the shop Wi-Fi.',
    401 => 'Please sign in again.',
    413 => 'This book is too big for the cloud copy.',
    403 when why == 'paused' => 'The Rieki cloud is paused for this business. Wi-Fi sync keeps working. Contact Rieki support.',
    _ => 'The Rieki cloud said: $why',
  };
}

/// One business's cloud mailbox, as seen from this device.
class CloudLink {
  /// Entries fetched per request when taking in.
  static int batch = 200;
  final RiekiStore Function() store;
  final Future<File> Function() file;
  final CloudClient client;
  CloudLink({required this.store, required this.file, CloudClient? client}) : client = client ?? CloudClient();

  CloudState? state;
  bool get on => state != null;

  /// The main's book stamp (SyncServer.nextStamp), shared with Wi-Fi sync.
  int Function()? stamp;

  Future<CloudState?> load() async => state = await CloudState.load(await file());
  /// Saves one at a time: the wait loop and a Wi-Fi sync handing out a
  /// device's key can save at the same moment (they collided, 2026-11-27).
  Future<void> save() {
    final next = _saving.then((_) async {
      final st = state;
      if (st != null) await st.save(await file());
    });
    _saving = next.catchError((_) {});
    return next;
  }

  Future<void> _saving = Future.value();

  Map<String, String> get _auth => {'x-business': state!.business, 'x-device': state!.device, 'x-secret': state!.secret};

  // ---------------- owner ----------------

  /// Main device: links a new cloud business to the owner's login and makes
  /// the business key. Returns the recovery code (shown once).
  Future<String> turnOn(String idToken, {required String name}) async {
    final me = store().device!;
    final st = CloudState(business: cloudId(), key: randomBytes(32), device: me.deviceId, secret: cloudId(24));
    await client.send(
      'POST',
      '/v1/businesses',
      headers: {'authorization': 'Bearer $idToken'},
      json: {'business': st.business, 'device': st.device, 'secret': st.secret, 'name': name},
    );
    state = st;
    await save();
    return recoveryCode(st.key);
  }

  /// This device stops using the cloud (the sealed copies stay there until
  /// the owner removes the business; nobody can open them without the key).
  Future<void> forget() async {
    state = null;
    final f = await file();
    if (f.existsSync()) await f.delete();
  }

  /// The owner's cloud businesses (for restore on a new phone).
  static Future<List<Map<String, Object?>>> businesses(String idToken, {CloudClient? client}) async {
    final r = await (client ?? CloudClient()).send('GET', '/v1/businesses', headers: {'authorization': 'Bearer $idToken'});
    return [for (final b in r.json as List) (b as Map).cast<String, Object?>()];
  }

  /// New phone: fetches the latest copy of [business], opens it with the
  /// recovery [code], makes this device the main and returns the book file
  /// (the caller swaps it in).
  Future<File> restore(String idToken, String business, String code) async {
    final key = keyFromRecoveryCode(code);
    if (key == null) throw CloudError('That recovery code is not right. Check each group of letters.');
    final r = await client.send(
      'GET',
      '/v1/owner/book',
      query: {'business': business},
      headers: {'authorization': 'Bearer $idToken'},
    );
    if (r.status == 404) throw CloudError('There is no cloud copy of this business yet.');
    final v = int.parse(r.headers['x-version'] ?? '0');
    final List<int> plain;
    try {
      plain = gzip.decode(unseal(key, r.body, 'cloud:book:$v'));
    } on SealError {
      throw CloudError('That recovery code does not open this business.');
    }
    final f = File('${Directory.systemTemp.path}/rieki-cloud-${DateTime.now().microsecondsSinceEpoch}.sqlite');
    await f.writeAsBytes(plain, flush: true);
    final me = store().device!;
    final st = CloudState(business: business, key: key, device: me.deviceId, secret: cloudId(24), book: v, lastCopy: DateTime.now());
    await client.send(
      'POST',
      '/v1/businesses',
      headers: {'authorization': 'Bearer $idToken'},
      json: {'business': business, 'device': st.device, 'secret': st.secret, 'name': me.name},
    );
    state = st;
    await save();
    return f;
  }

  // ---------------- both ----------------

  /// Waits (≤ ~25 s) until the business changes; true when it did.
  Future<bool> wait() async {
    final st = state!;
    final r = await client.send('GET', '/v1/wait', query: {'since': '${st.changes}'}, headers: _auth, timeout: const Duration(seconds: 60));
    final now = (r.json as Map)['changes'] as int;
    if (now == st.changes) return false;
    st.changes = now;
    await save();
    return true;
  }

  // ---------------- main ----------------

  /// What a helper gets in its Wi-Fi sync reply: false (cloud off here),
  /// null (it already has this business), or its credentials.
  Future<Object?> forDevice(String deviceId, String? has) async {
    final st = state;
    if (st == null) return false;
    if (has == st.business && st.secrets.containsKey(deviceId)) return null;
    final secret = st.secrets[deviceId] ?? cloudId(24);
    if (st.secrets[deviceId] != secret || has != st.business) {
      final name = store().pairedDevices.where((d) => d.deviceId == deviceId).firstOrNull?.name ?? '';
      await client.send('PUT', '/v1/devices/$deviceId', headers: _auth, json: {'secret': secret, 'name': name});
      st.secrets[deviceId] = secret;
      await save();
    }
    return {'business': st.business, 'key': _b64(st.key), 'device': deviceId, 'secret': secret};
  }

  Future<void> removeDevice(String deviceId) async {
    final st = state;
    if (st == null) return;
    st.secrets.remove(deviceId);
    await save();
    await client.send('DELETE', '/v1/devices/$deviceId', headers: _auth);
  }

  /// Seals and uploads the main book. Run in the main's queue (with Wi-Fi
  /// requests and [takeIn]): the stamp is taken just before the copy.
  Future<void> publish() async {
    final st = state!;
    final v = max(stamp?.call() ?? DateTime.now().millisecondsSinceEpoch, st.book + 1);
    final bytes = gzip.encode(await SyncServer.bookBytes(store()));
    await client.send('PUT', '/v1/book', query: {'version': '$v'}, headers: _auth, bytes: seal(st.key, bytes, 'cloud:book:$v'));
    st.book = v;
    st.lastCopy = DateTime.now();
    st.dirty = false;
    await save();
  }

  /// Takes in the entries helpers left in the cloud, through the same
  /// replay as Wi-Fi sync; then publishes the book (so it holds them) and
  /// confirms each entry. Returns how many were taken in now.
  Future<int> takeIn() async {
    final st = state!;
    final s = store();
    if (s.device?.role != DeviceRole.main || !s.pro.isPro) return 0;
    // In batches (a device away all day may bring hundreds of entries).
    final list = <Map<String, Object?>>[];
    var after = 0;
    while (true) {
      final r = await client.send('GET', '/v1/entries', query: {'after': '$after', 'limit': '$batch'}, headers: _auth);
      final got = [for (final e in r.json as List) (e as Map).cast<String, Object?>()];
      list.addAll(got);
      if (got.length < batch) break;
      after = got.last['seq'] as int;
    }
    if (list.isEmpty) return 0;
    final known = {for (final d in s.pairedDevices) d.deviceId};
    final byDevice = <String, List<(String, OutboxRow?)>>{};
    for (final e in list) {
      final uid = e['uid'] as String;
      OutboxRow? row;
      try {
        final o = jsonDecode(utf8.decode(unseal(st.key, base64.decode(e['sealed'] as String), 'cloud:entry:$uid'))) as Map<String, Object?>;
        if (o['uid'] == uid) {
          row = OutboxRow(
            id: o['id'] as int,
            uid: uid,
            createdAt: DateTime.parse(o['at'] as String),
            kind: o['kind'] as String,
            payload: o['payload'] as String,
            docNo: o['docNo'] as String? ?? '',
          );
        }
      } catch (_) {
        row = null;
      }
      (byDevice[e['from'] as String] ??= []).add((uid, row));
    }
    var applied = 0;
    final taken = <Map<String, String>>[], held = <Map<String, String>>[];
    Map<String, String> note(String device, String uid, Map<String, Object?> why) =>
        {'device': device, 'uid': uid, 'note': base64.encode(seal(st.key, utf8.encode(jsonEncode(why)), 'cloud:note:$device:$uid'))};
    for (final MapEntry(key: device, value: entries) in byDevice.entries) {
      if (!known.contains(device)) {
        for (final (uid, _) in entries) {
          held.add(note(device, uid, {'msg': 'This device was removed from the business.'}));
        }
        continue;
      }
      final rows = [for (final (_, row) in entries) ?row];
      final result = await s.sync.replay(device, rows);
      applied += result.applied;
      final why = {for (final h in await s.sync.heldFor(device)) h['uid']: h};
      for (final (uid, row) in entries) {
        if (row != null && result.taken.contains(uid)) {
          taken.add({'device': device, 'uid': uid});
        } else {
          held.add(note(device, uid, why[uid] ?? {'msg': 'This entry could not be opened.'}));
        }
      }
      await (s.db.update(s.db.pairedDevices)..where((d) => d.deviceId.equals(device))).write(
        PairedDevicesCompanion(lastSync: Value(DateTime.now())),
      );
    }
    await publish();
    await client.send('POST', '/v1/acks', headers: _auth, json: {'taken': taken, 'held': held});
    return applied;
  }

  /// Hand-over: [deviceId] is the main from now on (on the cloud too).
  Future<void> handOver(String deviceId) async {
    if (state == null) return;
    await client.send('POST', '/v1/main', headers: _auth, json: {'device': deviceId});
  }

  // ---------------- helper ----------------

  /// Takes credentials from the main's Wi-Fi reply (see [forDevice]).
  /// True when this device just joined the cloud (or left it).
  /// Helper: a book taken over Wi-Fi with stamp [at] — cloud copies up to
  /// it are older and are not taken.
  Future<void> tookOverWifi(int? at) async {
    final st = state;
    if (st == null || at == null || at <= st.book) return;
    st.book = at;
    await save();
  }

  Future<bool> adopt(Object? cloud) async {
    if (cloud == null) return false;
    if (cloud == false) {
      if (state == null) return false;
      await forget();
      return true;
    }
    final j = (cloud as Map).cast<String, Object?>();
    final st = state;
    if (st != null && st.business == j['business'] && st.secret == j['secret']) return false;
    state = CloudState(
      business: j['business'] as String,
      key: _unb64(j['key'] as String),
      device: j['device'] as String,
      secret: j['secret'] as String,
      book: st?.business == j['business'] ? st!.book : 0,
    );
    await save();
    return true;
  }

  /// Helper: sends this device's entries to the cloud and, once the main has
  /// decided on every one of them, takes in the main's latest book.
  Future<CloudRound> helperRound(Future<void> Function(File book, DeviceRow me) swapBook) async {
    final st = state!;
    final s = store();
    final me = s.device!;
    final outbox = await s.sync.prepare();
    final lastId = outbox.isEmpty ? 0 : outbox.map((o) => o.id).reduce(max);
    if (outbox.isNotEmpty) {
      await client.send('POST', '/v1/entries', headers: _auth, json: {
        'entries': [
          for (final o in outbox)
            {
              'uid': o.uid,
              'sealed': base64.encode(seal(
                st.key,
                utf8.encode(jsonEncode({'id': o.id, 'uid': o.uid, 'at': o.createdAt.toIso8601String(), 'kind': o.kind, 'payload': o.payload, 'docNo': o.docNo})),
                'cloud:entry:${o.uid}',
              )),
            },
        ],
      });
    }
    final decided = [for (final d in (await client.send('GET', '/v1/decided', headers: _auth)).json as List) (d as Map).cast<String, Object?>()];
    final done = {for (final d in decided) d['uid'] as String};
    if (outbox.any((o) => !done.contains(o.uid))) return CloudRound.waiting;

    // Only a book newer than this device's (it may have a newer one from
    // Wi-Fi): an older one could lack bills made here and reuse their numbers.
    final r = await client.send('GET', '/v1/book', query: {'after': '${st.book}'}, headers: _auth);
    if (r.status == 304 || r.status == 404) {
      // Entries decided but no newer book: the main publishes before it
      // confirms, so this should not happen — keep everything, try later.
      if (outbox.isNotEmpty) return CloudRound.waiting;
      if (done.isNotEmpty) await client.send('POST', '/v1/forget', headers: _auth, json: {'uids': done.toList()});
      return CloudRound.same;
    }
    final v = int.parse(r.headers['x-version'] ?? '0');
    if (v <= st.book) return CloudRound.same; // an older server: never go back
    final plain = gzip.decode(unseal(st.key, r.body, 'cloud:book:$v'));
    final f = File('${Directory.systemTemp.path}/rieki-cloud-${DateTime.now().microsecondsSinceEpoch}.sqlite');
    await f.writeAsBytes(plain, flush: true);
    final held = heldIn(f, me.deviceId);
    var swapped = false;
    if (await s.sync.takeInPlace(f, me.mainAddress, sentUpTo: lastId)) {
      await f.delete();
      await s.sync.setHeld(held);
    } else {
      await swapBook(f, me);
      swapped = true;
    }
    if (done.isNotEmpty) await client.send('POST', '/v1/forget', headers: _auth, json: {'uids': done.toList()});
    st.book = v;
    st.lastCopy = DateTime.now();
    await save();
    return swapped ? CloudRound.swapped : CloudRound.took;
  }

  /// One value from a book file (read-only).
  static Object? readOne(File book, String sql) {
    final db = sq.sqlite3.open(book.path, mode: sq.OpenMode.readOnly);
    try {
      final r = db.select(sql);
      return r.isEmpty ? null : r.first.values.first;
    } finally {
      db.close();
    }
  }

  /// What the main holds back from [device], read from its book (as Wi-Fi
  /// sync's `held` list).
  static List<Map<String, Object?>> heldIn(File book, String device) {
    final db = sq.sqlite3.open(book.path, mode: sq.OpenMode.readOnly);
    try {
      return [
        for (final r in db.select('SELECT key, kind, doc_no, error FROM sync_log WHERE error IS NOT NULL AND key LIKE ?', ['$device:%']))
          {'uid': (r['key'] as String).substring(device.length + 1), 'kind': r['kind'], 'no': r['doc_no'], 'msg': r['error']},
      ];
    } catch (_) {
      return const [];
    } finally {
      db.close();
    }
  }
}

enum CloudRound {
  /// Nothing new.
  same,

  /// Entries are in the cloud; the main has not taken them in yet.
  waiting,

  /// Took in the main's book.
  took,

  /// Took in the main's book by swapping the file (another app version).
  swapped,
}
