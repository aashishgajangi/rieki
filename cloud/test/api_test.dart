import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import 'package:rieki_cloud/api.dart';
import 'package:rieki_cloud/firebase_token.dart';
import 'package:rieki_cloud/server.dart';
import 'package:rieki_cloud/store.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

const project = 'test-project';

late RSAPrivateKey _priv;
late RSAPublicKey _pub;

String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');

String token(String uid, {String aud = project, int expIn = 3600, RSAPrivateKey? key, String kid = 'k1'}) {
  final t = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final head = _b64(utf8.encode(jsonEncode({'alg': 'RS256', 'kid': kid, 'typ': 'JWT'})));
  final body = _b64(utf8.encode(jsonEncode({
    'aud': aud,
    'iss': 'https://securetoken.google.com/$aud',
    'sub': uid,
    'iat': t - 10,
    'exp': t + expIn,
  })));
  final signer = RSASigner(SHA256Digest(), '0609608648016503040201')
    ..init(true, PrivateKeyParameter<RSAPrivateKey>(key ?? _priv));
  final sig = signer.generateSignature(Uint8List.fromList(utf8.encode('$head.$body')));
  return '$head.$body.${_b64(sig.bytes)}';
}

(RSAPublicKey, RSAPrivateKey) _keyPair() {
  final rnd = FortunaRandom()..seed(KeyParameter(Uint8List.fromList(List.generate(32, (_) => Random.secure().nextInt(256)))));
  final gen = RSAKeyGenerator()..init(ParametersWithRandom(RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64), rnd));
  final p = gen.generateKeyPair();
  return (p.publicKey as RSAPublicKey, p.privateKey as RSAPrivateKey);
}

void main() {
  late MemoryStore store;
  late Handler h;

  setUpAll(() {
    final k = _keyPair();
    _pub = k.$1;
    _priv = k.$2;
  });

  setUp(() {
    store = MemoryStore();
    final tokens = FirebaseTokens(project, keys: () async => {'k1': _pub});
    h = buildHandler(api: CloudApi(store, tokens, waitFor: const Duration(milliseconds: 300)));
  });

  Future<Response> call(String method, String path,
      {Object? json, List<int>? bytes, Map<String, String> headers = const {}}) {
    final body = json != null ? utf8.encode(jsonEncode(json)) : bytes;
    return Future.sync(() => h(Request(method, Uri.parse('http://cloud.test$path'), body: body, headers: headers)));
  }

  Map<String, String> dev(String d, String s) => {'x-business': 'shop-0001', 'x-device': d, 'x-secret': s};
  final mainH = dev('main-dev', 'main-secret-0123456789');
  final helpH = dev('help-dev', 'help-secret-0123456789');

  Future<void> turnOn() async {
    final r = await call('POST', '/v1/businesses',
        headers: {'authorization': 'Bearer ${token('owner-1')}'},
        json: {'business': 'shop-0001', 'device': 'main-dev', 'secret': 'main-secret-0123456789', 'name': 'Shop PC'});
    expect(r.statusCode, 200);
    final a = await call('PUT', '/v1/devices/help-dev', headers: mainH, json: {'secret': 'help-secret-0123456789', 'name': 'Pixel'});
    expect(a.statusCode, 200);
  }

  group('owner login', () {
    test('a valid Firebase token links the business; another login cannot take it', () async {
      await turnOn();
      expect(await store.ownerOf('shop-0001'), 'owner-1');
      final other = await call('POST', '/v1/businesses',
          headers: {'authorization': 'Bearer ${token('owner-2')}'},
          json: {'business': 'shop-0001', 'device': 'evil-dev', 'secret': 'x' * 20});
      expect(other.statusCode, 403);
      final list = jsonDecode(await (await call('GET', '/v1/businesses', headers: {'authorization': 'Bearer ${token('owner-1')}'})).readAsString()) as List;
      expect(list.single['id'], 'shop-0001');
      expect((list.single['devices'] as List).length, 2);
    });

    test('bad tokens are refused: wrong project, expired, wrong key, garbage', () async {
      final other = _keyPair().$2;
      for (final t in [token('u', aud: 'other'), token('u', expIn: -10), token('u', key: other), token('u', kid: 'nope'), 'abc.def.ghi', '']) {
        final r = await call('GET', '/v1/businesses', headers: {'authorization': 'Bearer $t'});
        expect(r.statusCode, 401, reason: t);
      }
    });
  });

  group('devices', () {
    test('wrong secret or unknown device is refused; helpers cannot add devices or publish', () async {
      await turnOn();
      expect((await call('GET', '/v1/book', headers: dev('main-dev', 'wrong-secret-000000000'))).statusCode, 401);
      expect((await call('GET', '/v1/book', headers: dev('nobody-1', 'main-secret-0123456789'))).statusCode, 401);
      expect((await call('PUT', '/v1/devices/third-1', headers: helpH, json: {'secret': 'x' * 20})).statusCode, 403);
      expect((await call('PUT', '/v1/book?version=1', headers: helpH, bytes: [1, 2, 3])).statusCode, 403);
      expect((await call('GET', '/v1/entries', headers: helpH)).statusCode, 403);
    });

    test('hand-over: the main names the new main; the old one is a helper after', () async {
      await turnOn();
      expect((await call('POST', '/v1/main', headers: helpH, json: {'device': 'help-dev'})).statusCode, 403);
      expect((await call('POST', '/v1/main', headers: mainH, json: {'device': 'nobody-1'})).statusCode, 404);
      expect((await call('POST', '/v1/main', headers: mainH, json: {'device': 'help-dev'})).statusCode, 200);
      expect((await call('PUT', '/v1/book?version=1', headers: mainH, bytes: [1])).statusCode, 403);
      expect((await call('PUT', '/v1/book?version=1', headers: helpH, bytes: [1])).statusCode, 200);
    });

    test('a removed device is locked out', () async {
      await turnOn();
      expect((await call('DELETE', '/v1/devices/help-dev', headers: mainH)).statusCode, 200);
      expect((await call('GET', '/v1/decided', headers: helpH)).statusCode, 401);
    });
  });

  test('book: main publishes sealed bytes, helper takes them in, same version answers 304', () async {
    await turnOn();
    expect((await call('GET', '/v1/book', headers: helpH)).statusCode, 404);
    expect((await call('PUT', '/v1/book?version=7', headers: mainH, bytes: [9, 8, 7])).statusCode, 200);
    final r = await call('GET', '/v1/book', headers: helpH);
    expect(r.statusCode, 200);
    expect(r.headers['x-version'], '7');
    expect(await r.read().expand((c) => c).toList(), [9, 8, 7]);
    expect((await call('GET', '/v1/book', headers: {...helpH, 'if-none-match': '7'})).statusCode, 304);
    // A device with a newer book (over Wi-Fi) never gets an older one.
    expect((await call('GET', '/v1/book?after=7', headers: helpH)).statusCode, 304);
    expect((await call('GET', '/v1/book?after=9', headers: helpH)).statusCode, 304);
    expect((await call('GET', '/v1/book?after=6', headers: helpH)).statusCode, 200);
    // Restore on a new phone through the owner's login.
    final o = await call('GET', '/v1/owner/book?business=shop-0001', headers: {'authorization': 'Bearer ${token('owner-1')}'});
    expect(o.statusCode, 200);
    final x = await call('GET', '/v1/owner/book?business=shop-0001', headers: {'authorization': 'Bearer ${token('owner-2')}'});
    expect(x.statusCode, 403);
  });

  test('entries: helper sends, main takes in and confirms, helper sees the outcome and forgets', () async {
    await turnOn();
    final sealed = base64.encode([1, 2, 3]);
    await call('POST', '/v1/entries', headers: helpH, json: {
      'entries': [
        {'uid': 'e1', 'sealed': sealed},
        {'uid': 'e2', 'sealed': sealed},
      ],
    });
    // Sending the same entry twice keeps one copy.
    await call('POST', '/v1/entries', headers: helpH, json: {
      'entries': [
        {'uid': 'e1', 'sealed': sealed},
      ],
    });
    final list = jsonDecode(await (await call('GET', '/v1/entries', headers: mainH)).readAsString()) as List;
    expect([for (final e in list) e['uid']], ['e1', 'e2']);
    expect(list.first['from'], 'help-dev');
    // In batches: the main asks for a few at a time.
    final first = jsonDecode(await (await call('GET', '/v1/entries?limit=1', headers: mainH)).readAsString()) as List;
    expect([for (final e in first) e['uid']], ['e1']);
    final rest = jsonDecode(await (await call('GET', '/v1/entries?after=${first.last['seq']}&limit=1', headers: mainH)).readAsString()) as List;
    expect([for (final e in rest) e['uid']], ['e2']);
    final after = list.last['seq'] as int;
    expect(jsonDecode(await (await call('GET', '/v1/entries?after=$after', headers: mainH)).readAsString()), isEmpty);

    await call('POST', '/v1/acks', headers: mainH, json: {
      'taken': [
        {'device': 'help-dev', 'uid': 'e1'},
      ],
      'held': [
        {'device': 'help-dev', 'uid': 'e2', 'note': base64.encode([5])},
      ],
    });
    final dec = jsonDecode(await (await call('GET', '/v1/decided', headers: helpH)).readAsString()) as List;
    expect({for (final d in dec) d['uid']: d['status']}, {'e1': 'taken', 'e2': 'held'});
    expect(dec.firstWhere((d) => d['uid'] == 'e2')['note'], base64.encode([5]));
    await call('POST', '/v1/forget', headers: helpH, json: {
      'uids': ['e1', 'e2'],
    });
    expect(jsonDecode(await (await call('GET', '/v1/decided', headers: helpH)).readAsString()), isEmpty);
  });

  test('wait: answers at once when behind, wakes on a change, times out quietly', () async {
    await turnOn();
    final now = jsonDecode(await (await call('GET', '/v1/wait?since=-1', headers: helpH)).readAsString())['changes'] as int;
    // Nothing new: answers after the wait with the same number.
    final quiet = jsonDecode(await (await call('GET', '/v1/wait?since=$now', headers: helpH)).readAsString());
    expect(quiet['changes'], now);
    // A change while waiting wakes the waiter early.
    final sw = Stopwatch()..start();
    final waiting = call('GET', '/v1/wait?since=$now', headers: helpH);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await call('PUT', '/v1/book?version=2', headers: mainH, bytes: [1]);
    final woke = jsonDecode(await (await waiting).readAsString());
    expect(woke['changes'], greaterThan(now));
    expect(sw.elapsedMilliseconds, lessThan(300));
  });

  test('every API answer is JSON or sealed bytes, never cached', () async {
    await turnOn();
    final r = await call('GET', '/v1/decided', headers: helpH);
    expect(r.headers['cache-control'], 'no-store');
  });
}
