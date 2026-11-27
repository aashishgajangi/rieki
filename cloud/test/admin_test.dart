import 'dart:convert';
import 'dart:typed_data';

import 'package:rieki_cloud/admin.dart';
import 'package:rieki_cloud/api.dart';
import 'package:rieki_cloud/firebase_token.dart';
import 'package:rieki_cloud/server.dart';
import 'package:rieki_cloud/stats.dart';
import 'package:rieki_cloud/store.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  test('authenticator codes: RFC 6238 test values', () {
    final secret = Uint8List.fromList(utf8.encode('12345678901234567890'));
    expect(AdminAuth.totp(secret, 59 ~/ 30), '287082');
    expect(AdminAuth.totp(secret, 1111111109 ~/ 30), '081804');
    expect(AdminAuth.totp(secret, 1234567890 ~/ 30), '005924');
    expect(unbase32(base32(secret)), secret);
    expect(base32(secret), 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
  });

  test('password hash: right one only', () {
    final a = AdminAuth(AdminAuth.hashPassword('correct horse battery', iterations: 1000), Uint8List(20));
    expect(a.checkPassword('correct horse battery'), isTrue);
    expect(a.checkPassword('correct horse batterY'), isFalse);
    expect(a.checkPassword(''), isFalse);
  });

  group('site', () {
    late MemoryStore store;
    late AdminAuth auth;
    late Handler admin, api;
    var clock = DateTime.utc(2026, 11, 27, 10);
    final secret = Uint8List.fromList(List.generate(20, (i) => i * 7));
    const pw = 'a long admin password';
    String code([int stepsAhead = 0]) => AdminAuth.totp(secret, clock.millisecondsSinceEpoch ~/ 30000 + stepsAhead);

    setUp(() async {
      clock = DateTime.utc(2026, 11, 27, 10);
      store = MemoryStore();
      auth = AdminAuth(AdminAuth.hashPassword(pw, iterations: 1000), secret, now: () => clock);
      admin = AdminSite(store, auth, ServerStats()).handler;
      api = buildHandler(api: CloudApi(store, FirebaseTokens('p', keys: () async => {})));
      await store.createBusiness('shop-0001', 'owner-1');
      await store.putDevice('shop-0001', 'main-dev', 'main-secret-0123456789', 'Shop PC', main: true);
      await store.putDevice('shop-0001', 'help-dev', 'help-secret-0123456789', '<script>alert(1)</script>', main: false);
    });

    Future<Response> get(String path, {String? cookie}) async =>
        admin(Request('GET', Uri.parse('https://admin.test$path'), headers: {'cookie': ?cookie}));
    Future<Response> post(String path, Map<String, String> form, {String? cookie, String ip = '1.2.3.4'}) async => admin(
      Request(
        'POST',
        Uri.parse('https://admin.test$path'),
        body: Uri(queryParameters: form).query,
        headers: {'content-type': 'application/x-www-form-urlencoded', 'cf-connecting-ip': ip, 'cookie': ?cookie},
      ),
    );
    Future<(String cookie, String form)> signIn() async {
      final r = await post('/login', {'password': pw, 'code': code()});
      expect(r.statusCode, 303);
      final cookie = r.headers['set-cookie']!.split(';').first;
      expect(r.headers['set-cookie'], allOf(contains('HttpOnly'), contains('Secure'), contains('SameSite=Strict')));
      final page = await (await get('/', cookie: cookie)).readAsString();
      final form = RegExp(r'name="form" value="([^"]+)"').firstMatch(page)!.group(1)!;
      return (cookie, form);
    }

    Future<int> deviceCall(String dev, String secret) async => (await api(
      Request('GET', Uri.parse('http://cloud.test/v1/decided'), headers: {'x-business': 'shop-0001', 'x-device': dev, 'x-secret': secret}),
    )).statusCode;

    test('every page needs the login; wrong password or code refused; a code works once', () async {
      for (final p in ['/', '/businesses', '/b/shop-0001']) {
        final r = await get(p);
        expect(r.statusCode, 303, reason: p);
        expect(r.headers['location'], '/login');
      }
      expect((await post('/login', {'password': 'wrong password!!', 'code': code()})).statusCode, 401);
      expect((await post('/login', {'password': pw, 'code': '000000'})).statusCode, 401);
      final c = code();
      expect((await post('/login', {'password': pw, 'code': c})).statusCode, 303);
      expect((await post('/login', {'password': pw, 'code': c})).statusCode, 401, reason: 'same code again');
      expect(await get('/', cookie: 'rieki_admin=made-up'), isA<Response>().having((r) => r.statusCode, 'status', 303));
    });

    test('5 wrong tries lock that address for 15 minutes; others too after 30 in an hour', () async {
      for (var i = 0; i < 5; i++) {
        await post('/login', {'password': 'nope nope nope', 'code': '123456'});
      }
      final locked = await post('/login', {'password': pw, 'code': code()});
      expect(locked.statusCode, 429, reason: 'even the right login waits');
      expect((await post('/login', {'password': pw, 'code': code()}, ip: '5.6.7.8')).statusCode, 303, reason: 'another address');
      clock = clock.add(const Duration(minutes: 16));
      expect((await post('/login', {'password': pw, 'code': code()})).statusCode, 303, reason: 'after 15 minutes');
      for (var i = 0; i < 30; i++) {
        await post('/login', {'password': 'nope nope nope', 'code': '123456'}, ip: '9.9.9.$i');
      }
      expect((await post('/login', {'password': pw, 'code': code(1)}, ip: '7.7.7.7')).statusCode, 429, reason: 'everyone, after 30 in an hour');
    });

    test('pages: counts and routing only, names escaped, no scripts, strict headers; session ends after 12 h', () async {
      final (cookie, _) = await signIn();
      for (final p in ['/', '/businesses', '/b/shop-0001']) {
        final r = await get(p, cookie: cookie);
        expect(r.statusCode, 200, reason: p);
        final html = await r.readAsString();
        expect(html.contains('<script'), isFalse, reason: '$p has no script');
        expect(r.headers['content-security-policy'], contains("default-src 'none'"));
        expect(r.headers['x-frame-options'], 'DENY');
      }
      final detail = await (await get('/b/shop-0001', cookie: cookie)).readAsString();
      expect(detail, contains('&lt;script&gt;alert(1)&lt;/script&gt;'));
      expect(detail, contains('Shop PC'));
      final overview = await (await get('/', cookie: cookie)).readAsString();
      expect(overview, contains('Businesses'));
      clock = clock.add(const Duration(hours: 13));
      expect((await get('/', cookie: cookie)).statusCode, 303, reason: 'signed out after 12 h');
    });

    test('actions need the page\'s form token; pause stops the devices, resume lets them back', () async {
      final (cookie, form) = await signIn();
      expect((await post('/b/shop-0001/suspend', {}, cookie: cookie)).statusCode, 403, reason: 'no form token');
      expect((await post('/b/shop-0001/suspend', {'form': 'forged'}, cookie: cookie)).statusCode, 403);
      expect(await deviceCall('help-dev', 'help-secret-0123456789'), 200);
      expect((await post('/b/shop-0001/suspend', {'form': form}, cookie: cookie)).statusCode, 303);
      expect(await deviceCall('help-dev', 'help-secret-0123456789'), 403, reason: 'paused');
      expect((await post('/b/shop-0001/resume', {'form': form}, cookie: cookie)).statusCode, 303);
      expect(await deviceCall('help-dev', 'help-secret-0123456789'), 200);
      expect((await store.adminLogRecent()).map((l) => l.$2), containsAll(['paused', 'resumed']));
    });

    test('remove a device; delete a business only with its id typed', () async {
      final (cookie, form) = await signIn();
      await post('/b/shop-0001/device/help-dev/remove', {'form': form}, cookie: cookie);
      expect(await deviceCall('help-dev', 'help-secret-0123456789'), 401);
      expect(await deviceCall('main-dev', 'main-secret-0123456789'), 200);
      expect((await post('/b/shop-0001/delete', {'form': form, 'confirm': 'shop-0002'}, cookie: cookie)).statusCode, 400);
      expect(await store.ownerOf('shop-0001'), 'owner-1');
      expect((await post('/b/shop-0001/delete', {'form': form, 'confirm': 'shop-0001'}, cookie: cookie)).statusCode, 303);
      expect(await store.ownerOf('shop-0001'), isNull);
      expect(await deviceCall('main-dev', 'main-secret-0123456789'), 401);
      expect((await store.adminLogRecent()).first.$2, 'deleted business');
    });
  });
}
