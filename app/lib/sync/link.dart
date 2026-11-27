import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show TableUpdateQuery, Value;

import '../data/backup_service.dart';
import '../data/db.dart';
import '../data/store.dart';
import 'keep_alive.dart';
import 'lan.dart';
import 'seal.dart';

/// The Wi-Fi link between a business's devices (docs/07-sync-design.md).
/// Plain HTTP on the local network only, every body sealed with AES-GCM:
/// the one-time pairing secret from the QR code while pairing, then each
/// device's own key. The main device serves; helpers ask.
const syncPort = 47321;

/// Names a device gets before anyone names it; a device's real model
/// ("Pixel 6a") replaces them, a name the owner typed never.
bool isGenericDeviceName(String n) {
  final x = n.trim().toLowerCase();
  return x.isEmpty || x == 'phone' || x == 'main device' || x == 'computer';
}

/// What a sync message may contain (raise when entries gain meaning an
/// older main would misread). 2 = 1.1.5: entry times (`_at`), merged row
/// changes (`also`). A main refuses a helper newer than itself.
const syncProtocol = 2;
const discoveryPort = 47322;

class SyncLinkError implements Exception {
  final String message;
  SyncLinkError(this.message);
  @override
  String toString() => message;
}

String _b64(List<int> b) => base64Encode(b);
Uint8List _unb64(String s) => base64Decode(s);

/// What the QR code on the main device carries.
class PairingOffer {
  final String address; // "192.168.1.5:47321"
  final String id; // business pairing id
  final Uint8List secret; // one-time, valid for [validFor]
  final String business;
  final DateTime made = DateTime.now();
  static const validFor = Duration(minutes: 10);
  PairingOffer(this.address, this.id, this.secret, this.business);

  bool get expired => DateTime.now().difference(made) > validFor;

  String encode() => jsonEncode({'rieki': 1, 'a': address, 'p': id, 's': _b64(secret), 'n': business});

  static PairingOffer? decode(String text) {
    try {
      final j = jsonDecode(text.trim()) as Map<String, Object?>;
      if (j['rieki'] != 1) return null;
      final a = j['a'] as String;
      if (parseLocal(a) == null) return null;
      return PairingOffer(a, j['p'] as String, _unb64(j['s'] as String), j['n'] as String? ?? '');
    } catch (_) {
      return null;
    }
  }
}

/// What the QR on a joining device without a camera carries (2026-11-26):
/// the main device scans it and sends its [PairingOffer] there, sealed with
/// [secret]. Then pairing goes on exactly as after scanning the main's QR.
class JoinRequest {
  final String address; // "192.168.1.7:40123" — this device, waiting
  final Uint8List secret; // one-time
  final String name; // shown on the main device
  JoinRequest(this.address, this.secret, this.name);

  String encode() => jsonEncode({'rieki': 1, 'j': address, 's': _b64(secret), 'd': name});

  static JoinRequest? decode(String text) {
    try {
      final j = jsonDecode(text.trim()) as Map<String, Object?>;
      if (j['rieki'] != 1) return null;
      final a = j['j'] as String;
      if (parseLocal(a) == null) return null;
      return JoinRequest(a, _unb64(j['s'] as String), j['d'] as String? ?? '');
    } catch (_) {
      return null;
    }
  }
}

/// Runs on a joining device while it shows its [JoinRequest] QR: waits for
/// the main device's offer. Local network only; one offer, then done.
class JoinListener {
  HttpServer? _http;
  final _offer = Completer<PairingOffer>();
  late final JoinRequest request;

  Future<PairingOffer> get offer => _offer.future;

  Future<JoinRequest> start(String name) async {
    final ips = await localAddresses();
    if (ips.isEmpty) throw SyncLinkError('This device is not on a Wi-Fi network.');
    _http = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    request = JoinRequest('${ips.first.address}:${_http!.port}', randomBytes(32), name);
    _http!.listen(_handle);
    return request;
  }

  Future<void> _handle(HttpRequest req) async {
    final res = req.response;
    try {
      final from = req.connectionInfo?.remoteAddress;
      if (from == null || !isLocalAddress(from) || req.method != 'POST' || req.uri.path != '/offer' || _offer.isCompleted) {
        res.statusCode = HttpStatus.forbidden;
        return;
      }
      final body = await req.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
      final o = PairingOffer.decode(utf8.decode(unseal(request.secret, body, 'offer')));
      if (o == null) {
        res.statusCode = HttpStatus.badRequest;
        return;
      }
      res.headers.contentType = ContentType.binary;
      res.add(seal(request.secret, utf8.encode('ok'), 'offer:reply'));
      _offer.complete(o);
    } on SealError {
      res.statusCode = HttpStatus.unauthorized;
    } catch (e) {
      res.statusCode = HttpStatus.internalServerError;
    } finally {
      await res.close();
    }
  }

  Future<void> stop() async {
    await _http?.close(force: true);
    _http = null;
  }
}

String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

// ======================================================================
// Main device
// ======================================================================

/// Runs on the main device while Rieki is open there.
class SyncServer {
  /// The live store (it is replaced when a book is restored).
  final RiekiStore Function() store;

  /// Called after this device handed the main book to another device.
  final void Function(String newMainAddress) onBecameHelper;

  SyncServer({required this.store, required this.onBecameHelper});

  /// Cloud (docs/10): what a helper gets in its sync reply — its cloud
  /// credentials, null (it has them), or false (cloud is off here).
  Future<Object?> Function(String deviceId, String? has)? cloudFor;

  /// The device this one last handed the main book to.
  String? handedTo;

  /// Every copy of the book this main gives out (Wi-Fi or cloud) gets a
  /// stamp: the main's clock in ms, always above the last one. Taken just
  /// before the copy is made, in the same queue, so a higher stamp always
  /// means a newer book — a helper never takes an older copy than it has.
  int lastStamp = 0;
  int nextStamp() => lastStamp = max(DateTime.now().millisecondsSinceEpoch, lastStamp + 1);

  /// How long `/wait` is held when nothing changes.
  static Duration waitFor = const Duration(seconds: 25);

  HttpServer? _http;
  RawDatagramSocket? _udp;
  PairingOffer? offer;
  String? _handoverTo;
  Timer? _handoverTimer;
  Future<void> _queue = Future.value();
  int get port => _http?.port ?? 0;

  /// Runs [f] in turn with the Wi-Fi requests (the cloud takes in entries
  /// through the same replay, never at the same time).
  Future<T> serial<T>(Future<T> Function() f) {
    final done = _queue.then((_) => f());
    _queue = done.then((_) {}, onError: (_) {});
    return done;
  }

  /// Goes up whenever the main book changes (2026-11-26): a helper waiting
  /// in `/wait` hears of it at once and syncs, instead of every 2 minutes.
  /// The device list itself (last synced, pairing) is not a book change.
  int version = 0;

  /// [version] with this run of the app, so a restarted main never looks
  /// unchanged to a helper that knew an older count.
  final String _session = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  String get token => '$_session.$version';
  Completer<void> _changed = Completer<void>();
  StreamSubscription<Object?>? _changes;
  static const _notBook = {'paired_devices', 'this_device'};

  /// Something helpers should see changed outside the book's own tables
  /// (a device renamed): they sync as for any change.
  void changed() => _bump();

  void _bump() {
    version++;
    final c = _changed;
    _changed = Completer<void>();
    c.complete();
  }
  bool get running => _http != null;

  /// Set while another device is taking over as main: nothing may be
  /// recorded here until it finishes or is called off.
  bool get handingOver => _handoverTo != null;

  Future<void> start({int port = syncPort}) async {
    if (_http != null) return;
    try {
      _http = await HttpServer.bind(InternetAddress.anyIPv4, port);
    } on SocketException {
      _http = await HttpServer.bind(InternetAddress.anyIPv4, 0); // port taken: any free one
    }
    // `/wait` may be held for a while: it must not hold up real syncs.
    _http!.listen(
      (req) => req.uri.path == '/wait'
          ? unawaited(_handle(req).catchError((_) {}))
          : _queue = _queue.then((_) => _handle(req)).catchError((_) {}),
    );
    _changes = store().db.tableUpdates(TableUpdateQuery.any()).listen((u) {
      if (u.any((t) => !_notBook.contains(t.table))) _bump();
    });
    try {
      _udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, discoveryPort, reuseAddress: true);
      _udp!.listen((e) {
        if (e != RawSocketEvent.read) return;
        final d = _udp!.receive();
        if (d == null || !isLocalAddress(d.address)) return;
        final msg = utf8.decode(d.data, allowMalformed: true);
        final pid = store().device?.pairingId;
        if (pid != null && msg == 'RIEKI?$pid') {
          _udp!.send(utf8.encode('RIEKI!$pid:${_http!.port}'), d.address, d.port);
        }
      });
    } catch (_) {
      // Discovery is a convenience; the saved address still works.
    }
  }

  Future<void> stop() async {
    _handoverTimer?.cancel();
    _handoverTo = null;
    await _changes?.cancel();
    _changes = null;
    _bump(); // let any waiting helper go
    await _http?.close(force: true);
    _http = null;
    _udp?.close();
    _udp = null;
  }

  /// Makes a fresh one-time QR offer (also starts the server).
  Future<PairingOffer> newOffer() async {
    await start();
    final s = store();
    var pid = s.device!.pairingId;
    if (pid == null) {
      pid = _hex(randomBytes(8));
      await s.db.update(s.db.thisDevice).write(ThisDeviceCompanion(pairingId: Value(pid)));
    }
    final ips = await localAddresses();
    if (ips.isEmpty) throw SyncLinkError('This device is not on a Wi-Fi network.');
    return offer = PairingOffer('${ips.first.address}:$port', pid, randomBytes(32), s.business?.name ?? '');
  }

  Future<void> _handle(HttpRequest req) async {
    final res = req.response;
    try {
      final from = req.connectionInfo?.remoteAddress;
      if (from == null || !isLocalAddress(from)) {
        res.statusCode = HttpStatus.forbidden;
        return;
      }
      if (req.method != 'POST') {
        res.statusCode = HttpStatus.methodNotAllowed;
        return;
      }
      final body = await req.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
      final path = req.uri.path;
      if (path == '/pair') {
        return await _pair(req, res, body);
      }
      final dev = req.headers.value('x-device') ?? '';
      final s = store();
      final row = await (s.db.select(s.db.pairedDevices)..where((d) => d.deviceId.equals(dev))).getSingleOrNull();
      if (row == null) {
        res.statusCode = HttpStatus.unauthorized; // unpaired or unknown
        return;
      }
      final key = _unb64(row.key);
      final msg = jsonDecode(utf8.decode(unseal(key, body, path))) as Map<String, Object?>;
      final reply = await _route(path, row, msg, from);
      res.headers.contentType = ContentType.binary;
      res.add(seal(key, utf8.encode(jsonEncode(reply)), '$path:reply'));
    } on SealError {
      res.statusCode = HttpStatus.unauthorized;
    } catch (e) {
      res.statusCode = HttpStatus.internalServerError;
      res.write('$e');
    } finally {
      await res.close();
    }
  }

  Future<void> _pair(HttpRequest req, HttpResponse res, List<int> body) async {
    final o = offer;
    if (o == null || o.expired || req.headers.value('x-pair') != o.id) {
      res.statusCode = HttpStatus.gone; // ask the main device for a new QR code
      return;
    }
    final msg = jsonDecode(utf8.decode(unseal(o.secret, body, 'pair'))) as Map<String, Object?>;
    offer = null; // one use only
    final s = store();
    final me = s.device!;
    final devices = await s.db.select(s.db.pairedDevices).get();
    // The main device lists itself too, so a later main knows it.
    if (!devices.any((d) => d.deviceId == me.deviceId)) {
      await s.db.into(s.db.pairedDevices).insert(
        PairedDevicesCompanion.insert(
          deviceId: me.deviceId,
          name: me.name.isEmpty ? 'Main device' : me.name,
          seriesCode: me.seriesCode,
          key: _b64(randomBytes(32)),
        ),
      );
    }
    final deviceId = msg['deviceId'] as String;
    final existing = devices.where((d) => d.deviceId == deviceId).firstOrNull;
    final count = {me.deviceId, for (final d in devices) d.deviceId, deviceId}.length;
    if (existing == null && count > s.pro.devices) {
      res.statusCode = HttpStatus.paymentRequired;
      res.write(s.pro.isPro
          ? 'This business already uses ${s.pro.devices} devices. Remove one on the main device first.'
          : 'More than one device needs Rieki Pro. On the main device: Settings → Rieki Pro.');
      return;
    }
    final used = {me.seriesCode, for (final d in devices) d.seriesCode};
    final series = existing?.seriesCode ??
        'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('').firstWhere((c) => !used.contains(c), orElse: () => '');
    if (series.isEmpty) throw SyncLinkError('No bill series letters left');
    final key = existing?.key ?? _b64(randomBytes(32));
    await s.db.into(s.db.pairedDevices).insertOnConflictUpdate(
      PairedDevicesCompanion.insert(
        deviceId: deviceId,
        name: msg['name'] as String? ?? 'Phone',
        seriesCode: series,
        key: key,
      ),
    );
    res.headers.contentType = ContentType.binary;
    res.add(
      seal(
        o.secret,
        utf8.encode(jsonEncode({'series': series, 'key': key, 'pairingId': o.id, 'business': o.business})),
        'pair:reply',
      ),
    );
  }

  Future<Map<String, Object?>> _route(String path, PairedDeviceRow from, Map<String, Object?> msg, InternetAddress ip) async {
    final s = store();
    final me = s.device!;
    if (me.role != DeviceRole.main) {
      // A repeated confirmation (the first reply was lost): already done.
      if (path == '/handover/confirm' && me.mainAddress == '${ip.address}:${msg['port']}') return {'ok': true};
      return {'notMain': true, 'mainAddress': me.mainAddress};
    }
    switch (path) {
      case '/sync' || '/handover':
        if ((msg['proto'] as int? ?? 1) > syncProtocol) {
          return {'busy': 'This device has a newer Rieki than the main device. Update Rieki on the main device, then sync again.'};
        }
        if (!s.pro.isPro) {
          return {'busy': 'Rieki Pro has ended on the main device, so devices don\'t sync now. Each device keeps its data; renew Pro to sync again.'};
        }
        if (_handoverTo != null && _handoverTo != from.deviceId) {
          return {'busy': 'Another device is taking over as main. Try again in a minute.'};
        }
        final rows = [
          for (final o in (msg['outbox'] as List).cast<Map<String, Object?>>())
            OutboxRow(
              id: o['id'] as int,
              uid: o['uid'] as String,
              createdAt: DateTime.parse(o['at'] as String),
              kind: o['kind'] as String,
              payload: o['payload'] as String,
              docNo: o['docNo'] as String? ?? '',
            ),
        ];
        final result = await s.sync.replay(from.deviceId, rows);
        await (s.db.update(s.db.pairedDevices)..where((d) => d.deviceId.equals(from.deviceId))).write(
          PairedDevicesCompanion(lastSync: Value(DateTime.now())),
        );
        // Nothing sent, and the helper already has this book: say so instead
        // of sending the whole book again (the 2-minute fallback sync).
        // A helper with a generic name ("Phone") is named by its model.
        final model = (msg['model'] as String?)?.trim() ?? '';
        if (model.isNotEmpty && isGenericDeviceName(from.name)) {
          await (s.db.update(s.db.pairedDevices)..where((d) => d.deviceId.equals(from.deviceId)))
              .write(PairedDevicesCompanion(name: Value(model)));
        }
        final held = await s.sync.heldFor(from.deviceId);
        // Cloud credentials travel only inside this sealed reply (docs/10).
        Object? cloud;
        try {
          cloud = await cloudFor?.call(from.deviceId, msg['cloud'] as String?);
        } catch (_) {
          cloud = null; // cloud not reachable now: next sync
        }
        // The name the owner sees in the device list (renameable), so helpers
        // can say which device is the main.
        final mainName = s.pairedDevices.where((d) => d.deviceId == me.deviceId).firstOrNull?.name ?? me.name;
        if (path == '/sync' && rows.isEmpty && msg['have'] == token) {
          return {'applied': 0, 'problems': <String>[], 'same': true, 'mainName': mainName, 'version': token, 'taken': <String>[], 'held': held, 'cloud': cloud};
        }
        if (path == '/handover') {
          // Stop recording here until the other device confirms (or 2 min pass).
          _handoverTo = from.deviceId;
          s.sync.paused = true;
          _handoverTimer?.cancel();
          _handoverTimer = Timer(const Duration(minutes: 2), () {
            _handoverTo = null;
            store().sync.paused = false;
          });
        }
        final at = nextStamp();
        final book = await bookBytes(s);
        return {
          'applied': result.applied,
          'problems': result.problems,
          'book': _b64(gzip.encode(book)),
          'at': at,
          'mainName': mainName,
          'version': token,
          // Per-entry confirmation (docs/08 C).
          'taken': result.taken,
          'held': held,
          'cloud': cloud,
        };
      case '/wait':
        // Answer when the book changes, or after a while with no change.
        if (msg['version'] == token) {
          await _changed.future.timeout(waitFor, onTimeout: () {});
        }
        return {'version': token};
      case '/handover/confirm':
        if (_handoverTo != from.deviceId) return {'ok': false};
        _handoverTimer?.cancel();
        final address = '${ip.address}:${msg['port']}';
        await s.db.update(s.db.thisDevice).write(
          ThisDeviceCompanion(role: const Value(DeviceRole.helper), mainAddress: Value(address)),
        );
        _handoverTo = null;
        handedTo = from.deviceId;
        s.sync.paused = false;
        // After this reply has gone out.
        Timer(const Duration(milliseconds: 400), () => onBecameHelper(address));
        return {'ok': true};
      default:
        throw SyncLinkError('Unknown request $path');
    }
  }

  /// A snapshot of the open book (sent to helpers; sealed for the cloud).
  static Future<List<int>> bookBytes(RiekiStore s) async {
    final f = File('${Directory.systemTemp.path}/rieki-book-${DateTime.now().microsecondsSinceEpoch}.sqlite');
    await BackupService(s.db).snapshotTo(f);
    final bytes = await f.readAsBytes();
    await f.delete();
    return bytes;
  }
}

// ======================================================================
// Helper device
// ======================================================================

class PairReply {
  final String series, key, pairingId, business;
  PairReply(this.series, this.key, this.pairingId, this.business);
}

class SyncReply {
  final int applied;
  final List<String> problems;
  final List<int> book;

  /// The main book's change token this book matches (null: older main).
  final String? version;

  /// Outbox uids the main took in (now or before); null from a main before
  /// 1.4, which confirms nothing per entry.
  final List<String>? taken;

  /// What the main holds back from this device: uid, kind, no, msg.
  final List<Map<String, Object?>> held;

  /// The main device's name as in the device list ('' from older mains).
  final String mainName;

  /// Cloud credentials from the main (see [SyncServer.cloudFor]).
  final Object? cloud;

  /// The book's stamp (see [SyncServer.nextStamp]); null from older mains.
  final int? at;

  /// The main book has not changed since [SyncClient.sync]'s `have`: no book.
  bool get same => book.isEmpty;
  SyncReply(this.applied, this.problems, this.book, [this.version, this.taken, this.held = const [], this.mainName = '', this.cloud, this.at]);
}

/// The main device moved; [address] is where it is now (may be empty).
class NotMain implements Exception {
  final String address;
  NotMain(this.address);
}

class SyncClient {
  static HttpClient _client() => HttpClient()
    ..connectionTimeout = const Duration(seconds: 5)
    ..findProxy = (_) => 'DIRECT'; // never through a proxy

  static Future<List<int>> _post(String address, String path, Map<String, String> headers, List<int> body) async {
    final target = parseLocal(address);
    if (target == null) throw SyncLinkError('$address is not on the local network');
    final (ip, port) = target;
    final c = _client();
    try {
      final req = await c.postUrl(Uri(scheme: 'http', host: ip.address, port: port, path: path));
      headers.forEach(req.headers.set);
      req.headers.contentType = ContentType.binary;
      req.add(body);
      final res = await req.close().timeout(const Duration(minutes: 3));
      final bytes = await res.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
      if (res.statusCode == HttpStatus.gone) {
        throw SyncLinkError('This pairing code has expired or was used. Show a new QR code on the main device.');
      }
      if (res.statusCode == HttpStatus.paymentRequired) throw SyncLinkError(utf8.decode(bytes, allowMalformed: true));
      if (res.statusCode == HttpStatus.unauthorized) {
        throw SyncLinkError('The main device does not know this device any more. Pair it again.');
      }
      if (res.statusCode != HttpStatus.ok) throw SyncLinkError('The main device said: ${utf8.decode(bytes, allowMalformed: true)}');
      return bytes;
    } on SocketException {
      throw SyncLinkError('Could not reach the main device. Is Rieki open on it, on the same Wi-Fi?');
    } on TimeoutException {
      throw SyncLinkError('The main device did not answer in time.');
    } finally {
      c.close(force: true);
    }
  }

  static Future<PairReply> pair(PairingOffer o, {required String deviceId, required String name}) async {
    final body = seal(o.secret, utf8.encode(jsonEncode({'deviceId': deviceId, 'name': name})), 'pair');
    final bytes = await _post(o.address, '/pair', {'x-pair': o.id}, body);
    final j = jsonDecode(utf8.decode(unseal(o.secret, bytes, 'pair:reply'))) as Map<String, Object?>;
    return PairReply(j['series'] as String, j['key'] as String, j['pairingId'] as String, j['business'] as String? ?? '');
  }

  /// Main device: sends its one-time offer to a device showing a
  /// [JoinRequest] QR (a computer without a camera).
  static Future<void> sendOffer(JoinRequest r, PairingOffer o) async {
    try {
      final bytes = await _post(r.address, '/offer', const {}, seal(r.secret, utf8.encode(o.encode()), 'offer'));
      unseal(r.secret, bytes, 'offer:reply');
    } on SyncLinkError {
      throw SyncLinkError(
        'Could not reach ${r.name.isEmpty ? 'that device' : r.name}. Is its code still showing, on the same Wi-Fi?',
      );
    } on SealError {
      throw SyncLinkError('That device did not answer correctly. Show a new code on it and scan again.');
    }
  }

  static Future<Map<String, Object?>> call(
    String address,
    String path, {
    required String deviceId,
    required String key,
    required Map<String, Object?> body,
  }) async {
    if (parseLocal(address) == null) throw SyncLinkError('$address is not on the local network');
    final k = _unb64(key);
    final bytes = await _post(address, path, {'x-device': deviceId}, seal(k, utf8.encode(jsonEncode(body)), path));
    final j = jsonDecode(utf8.decode(unseal(k, bytes, '$path:reply'))) as Map<String, Object?>;
    if (j['notMain'] == true) throw NotMain(j['mainAddress'] as String? ?? '');
    if (j['busy'] != null) throw SyncLinkError(j['busy'] as String);
    return j;
  }

  /// Sends the outbox; gets back what was taken in and the main book.
  static Future<SyncReply> sync(
    String address, {
    required String deviceId,
    required String key,
    required List<OutboxRow> outbox,
    bool handover = false,
    String? have,
    String? cloud,
  }) async {
    final j = await call(
      address,
      handover ? '/handover' : '/sync',
      deviceId: deviceId,
      key: key,
      body: {
        'proto': syncProtocol,
        'have': ?have,
        // The cloud business this device already has (docs/10).
        'cloud': ?cloud,
        // This phone's model, so the main can name it (only replaces a
        // generic name like "Phone").
        'model': ?SyncKeepAlive.model,
        'outbox': [
          for (final o in outbox)
            {'id': o.id, 'uid': o.uid, 'at': o.createdAt.toIso8601String(), 'kind': o.kind, 'payload': o.payload, 'docNo': o.docNo},
        ],
      },
    );
    return SyncReply(
      j['applied'] as int,
      (j['problems'] as List).cast<String>(),
      j['same'] == true ? const <int>[] : gzip.decode(_unb64(j['book'] as String)),
      j['version']?.toString(),
      (j['taken'] as List?)?.cast<String>(),
      [for (final h in (j['held'] as List?) ?? const []) (h as Map).cast<String, Object?>()],
      j['mainName'] as String? ?? '',
      j['cloud'],
      j['at'] as int?,
    );
  }

  /// Waits until the main book differs from [version] (or a while passes);
  /// returns the main's change count now.
  static Future<String?> wait(String address, {required String deviceId, required String key, required String? version}) async {
    final j = await call(address, '/wait', deviceId: deviceId, key: key, body: {'version': version});
    return j['version']?.toString();
  }

  /// Asks the local network where this business's main device is now.
  static Future<String?> discover(String pairingId, {Duration wait = const Duration(seconds: 2)}) async {
    RawDatagramSocket? s;
    try {
      s = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      s.broadcastEnabled = true;
      final done = Completer<String?>();
      s.listen((e) {
        if (e != RawSocketEvent.read) return;
        final d = s!.receive();
        if (d == null || !isLocalAddress(d.address)) return;
        final msg = utf8.decode(d.data, allowMalformed: true);
        if (msg.startsWith('RIEKI!$pairingId:') && !done.isCompleted) {
          done.complete('${d.address.address}:${msg.substring('RIEKI!$pairingId:'.length)}');
        }
      });
      s.send(utf8.encode('RIEKI?$pairingId'), InternetAddress('255.255.255.255'), discoveryPort);
      return await done.future.timeout(wait, onTimeout: () => null);
    } catch (_) {
      return null;
    } finally {
      s?.close();
    }
  }
}
