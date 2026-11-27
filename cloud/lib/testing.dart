import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import 'package:shelf/shelf_io.dart' as io;

import 'api.dart';
import 'firebase_token.dart';
import 'server.dart';
import 'store.dart';

/// For tests only (here and in the app's cloud sync tests): the cloud on
/// 127.0.0.1 with an in-memory store, and logins signed by a test key in
/// place of Firebase's.
class TestCloud {
  static const project = 'test-project';
  final HttpServer http;
  final MemoryStore store;
  final RSAPrivateKey _key;
  TestCloud._(this.http, this.store, this._key);

  Uri get address => Uri.parse('http://127.0.0.1:${http.port}');

  static Future<TestCloud> start({Duration waitFor = const Duration(milliseconds: 300)}) async {
    final rnd = FortunaRandom()..seed(KeyParameter(Uint8List.fromList(List.generate(32, (_) => Random.secure().nextInt(256)))));
    final gen = RSAKeyGenerator()..init(ParametersWithRandom(RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64), rnd));
    final pair = gen.generateKeyPair();
    final store = MemoryStore();
    final tokens = FirebaseTokens(project, keys: () async => {'k1': pair.publicKey as RSAPublicKey});
    final http = await io.serve(buildHandler(api: CloudApi(store, tokens, waitFor: waitFor)), InternetAddress.loopbackIPv4, 0);
    return TestCloud._(http, store, pair.privateKey as RSAPrivateKey);
  }

  /// A login token for [uid], as Firebase would give the app.
  String token(String uid) {
    String b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
    final t = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final head = b64(utf8.encode(jsonEncode({'alg': 'RS256', 'kid': 'k1', 'typ': 'JWT'})));
    final body = b64(utf8.encode(jsonEncode({
      'aud': project,
      'iss': 'https://securetoken.google.com/$project',
      'sub': uid,
      'iat': t - 10,
      'exp': t + 3600,
    })));
    final signer = RSASigner(SHA256Digest(), '0609608648016503040201')..init(true, PrivateKeyParameter<RSAPrivateKey>(_key));
    return '$head.$body.${b64(signer.generateSignature(Uint8List.fromList(utf8.encode('$head.$body'))).bytes)}';
  }

  Future<void> close() => http.close(force: true);
}
