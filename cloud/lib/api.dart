import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'firebase_token.dart';
import 'store.dart';

/// The mailbox API (docs/10-cloud.md). Owner calls carry the Firebase ID
/// token; device calls carry the business id, device id and the device's
/// secret (stored only as a hash). Everything stored is sealed on the devices.
class CloudApi {
  final CloudStore store;
  final FirebaseTokens tokens;
  final Duration waitFor;
  static const maxBook = 32 * 1024 * 1024;
  static const maxEntries = 8 * 1024 * 1024;
  static final _id = RegExp(r'^[A-Za-z0-9_-]{6,64}$');

  CloudApi(this.store, this.tokens, {this.waitFor = const Duration(seconds: 25)});

  static Response _json(Object? body, {int status = 200}) => Response(
        status,
        body: jsonEncode(body),
        headers: {'content-type': 'application/json', 'cache-control': 'no-store'},
      );

  static Response _no(int status, String why) => _json({'error': why}, status: status);

  Future<String?> _owner(Request r) async {
    final h = r.headers['authorization'] ?? '';
    if (!h.startsWith('Bearer ')) return null;
    return tokens.uidOf(h.substring(7));
  }

  Future<(String, DeviceRec)?> _device(Request r) async {
    final b = r.headers['x-business'] ?? '', d = r.headers['x-device'] ?? '', s = r.headers['x-secret'] ?? '';
    if (!_id.hasMatch(b) || !_id.hasMatch(d) || s.length < 16) return null;
    final dev = await store.checkDevice(b, d, s);
    if (dev != null && dev.suspended) throw _Paused();
    return dev == null ? null : (b, dev);
  }

  /// A paused business (admin): its devices are told so, plainly.
  Middleware get paused => (inner) => (req) async {
    try {
      return await inner(req);
    } on _Paused {
      return _no(403, 'paused');
    }
  };

  static Future<Uint8List?> _bytes(Request r, int max) async {
    final out = BytesBuilder(copy: false);
    await for (final chunk in r.read()) {
      out.add(chunk);
      if (out.length > max) return null;
    }
    return out.takeBytes();
  }

  static Future<Map<String, Object?>?> _body(Request r, int max) async {
    final b = await _bytes(r, max);
    if (b == null) return null;
    try {
      return jsonDecode(utf8.decode(b)) as Map<String, Object?>;
    } catch (_) {
      return null;
    }
  }

  void mount(Router r) {
    // ---- owner (Firebase login) ----
    r.post('/v1/businesses', (Request req) async {
      final uid = await _owner(req);
      if (uid == null) return _no(401, 'sign in again');
      final j = await _body(req, 64 * 1024);
      final b = j?['business'] as String? ?? '', d = j?['device'] as String? ?? '', s = j?['secret'] as String? ?? '';
      if (!_id.hasMatch(b) || !_id.hasMatch(d) || s.length < 16) return _no(400, 'bad request');
      final owner = await store.ownerOf(b);
      if (owner != null && owner != uid) return _no(403, 'this business belongs to another login');
      if (owner != null && await store.suspended(b)) return _no(403, 'paused');
      await store.createBusiness(b, uid);
      await store.putDevice(b, d, s, j?['name'] as String? ?? '', main: true);
      return _json({'ok': true});
    });
    r.get('/v1/businesses', (Request req) async {
      final uid = await _owner(req);
      if (uid == null) return _no(401, 'sign in again');
      return _json([
        for (final b in await store.businessesOf(uid))
          {'id': b, 'book': await store.bookVersion(b), 'devices': [for (final d in await store.devices(b)) d.toJson()]},
      ]);
    });
    // Restore on a new phone: the sealed book (opened there with the recovery code).
    r.get('/v1/owner/book', (Request req) async {
      final uid = await _owner(req);
      if (uid == null) return _no(401, 'sign in again');
      final b = req.url.queryParameters['business'] ?? '';
      if (await store.ownerOf(b) != uid) return _no(403, 'not your business');
      if (await store.suspended(b)) return _no(403, 'paused');
      final book = await store.book(b);
      if (book == null) return _no(404, 'no copy yet');
      return Response.ok(book, headers: {'content-type': 'application/octet-stream', 'x-version': '${await store.bookVersion(b)}'});
    });

    // ---- devices ----
    r.put('/v1/devices/<id>', (Request req, String id) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      if (!me.$2.main) return _no(403, 'only the main device adds devices');
      final j = await _body(req, 64 * 1024);
      final s = j?['secret'] as String? ?? '';
      if (!_id.hasMatch(id) || s.length < 16) return _no(400, 'bad request');
      await store.putDevice(me.$1, id, s, j?['name'] as String? ?? '', main: false);
      return _json({'ok': true});
    });
    r.delete('/v1/devices/<id>', (Request req, String id) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      if (!me.$2.main) return _no(403, 'only the main device removes devices');
      await store.removeDevice(me.$1, id);
      return _json({'ok': true});
    });
    // Hand-over: the main names the device that takes over (it must be joined).
    r.post('/v1/main', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      if (!me.$2.main) return _no(403, 'only the main device hands over');
      final d = (await _body(req, 1024))?['device'] as String? ?? '';
      if (!(await store.devices(me.$1)).any((x) => x.id == d)) return _no(404, 'unknown device');
      await store.setMain(me.$1, d);
      return _json({'ok': true});
    });
    r.put('/v1/book', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      if (!me.$2.main) return _no(403, 'only the main device publishes the book');
      final v = int.tryParse(req.url.queryParameters['version'] ?? '');
      if (v == null || v < 1) return _no(400, 'version');
      final bytes = await _bytes(req, maxBook);
      if (bytes == null || bytes.isEmpty) return _no(413, 'book too big');
      await store.putBook(me.$1, v, bytes);
      return _json({'ok': true});
    });
    r.get('/v1/book', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      final v = await store.bookVersion(me.$1);
      if (v == null) return _no(404, 'no copy yet');
      if (req.headers['if-none-match'] == '$v') return Response(304);
      // Only a book newer than the one the device has (it may have taken a
      // newer one over Wi-Fi): never send it back in time.
      final after = int.tryParse(req.url.queryParameters['after'] ?? '');
      if (after != null && v <= after) return Response(304);
      return Response.ok(await store.book(me.$1), headers: {'content-type': 'application/octet-stream', 'x-version': '$v'});
    });
    r.post('/v1/entries', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      final j = await _body(req, maxEntries);
      final list = (j?['entries'] as List?)?.cast<Map<String, Object?>>();
      if (list == null) return _no(400, 'bad request');
      await store.addEntries(me.$1, me.$2.id, [
        for (final e in list) (e['uid'] as String, base64.decode(e['sealed'] as String)),
      ]);
      return _json({'ok': true});
    });
    r.get('/v1/entries', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      if (!me.$2.main) return _no(403, 'only the main device takes in entries');
      final after = int.tryParse(req.url.queryParameters['after'] ?? '') ?? 0;
      final limit = (int.tryParse(req.url.queryParameters['limit'] ?? '') ?? 500).clamp(1, 2000);
      return _json([
        for (final e in await store.newEntries(me.$1, after: after, limit: limit))
          {'seq': e.seq, 'from': e.fromDevice, 'uid': e.uid, 'sealed': base64.encode(e.sealed)},
      ]);
    });
    r.post('/v1/acks', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      if (!me.$2.main) return _no(403, 'only the main device confirms entries');
      final j = await _body(req, maxEntries);
      if (j == null) return _no(400, 'bad request');
      await store.ack(
        me.$1,
        taken: [for (final t in (j['taken'] as List? ?? const []).cast<Map<String, Object?>>()) (t['device'] as String, t['uid'] as String)],
        held: [
          for (final h in (j['held'] as List? ?? const []).cast<Map<String, Object?>>())
            (h['device'] as String, h['uid'] as String, base64.decode(h['note'] as String)),
        ],
      );
      return _json({'ok': true});
    });
    r.get('/v1/decided', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      return _json([
        for (final e in await store.decided(me.$1, me.$2.id))
          {'uid': e.uid, 'status': e.status, if (e.note != null) 'note': base64.encode(e.note!)},
      ]);
    });
    r.post('/v1/forget', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      final j = await _body(req, 1024 * 1024);
      await store.forget(me.$1, me.$2.id, (j?['uids'] as List? ?? const []).cast<String>());
      return _json({'ok': true});
    });
    // One waiting request per device: answered when the business changes.
    r.get('/v1/wait', (Request req) async {
      final me = await _device(req);
      if (me == null) return _no(401, 'unknown device');
      final since = int.tryParse(req.url.queryParameters['since'] ?? '') ?? -1;
      var now = await store.changes(me.$1);
      if (now == since) {
        try {
          await store.changed.firstWhere((b) => b == me.$1).timeout(waitFor);
        } on TimeoutException {
          // nothing new
        }
        now = await store.changes(me.$1);
      }
      return _json({'changes': now});
    });
  }
}

class _Paused implements Exception {}
