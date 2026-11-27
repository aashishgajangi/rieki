import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Checks a Firebase Authentication ID token (the owner's mobile-OTP or
/// Google sign-in on the phone) against Google's public keys. Needs only the
/// project id — no secret. docs/10-cloud.md.
class FirebaseTokens {
  final String projectId;

  /// kid → RSA key. Fetched from Google and cached; tests set their own.
  final Future<Map<String, RSAPublicKey>> Function() keys;
  final DateTime Function() now;

  FirebaseTokens(this.projectId, {Future<Map<String, RSAPublicKey>> Function()? keys, DateTime Function()? now})
      : keys = keys ?? _GoogleKeys().get,
        now = now ?? DateTime.now;

  /// The signed-in person's uid (Firebase `sub`), or null when the token is
  /// not valid for this project right now.
  Future<String?> uidOf(String token) async {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final head = jsonDecode(utf8.decode(_b64(parts[0]))) as Map<String, Object?>;
      final body = jsonDecode(utf8.decode(_b64(parts[1]))) as Map<String, Object?>;
      if (head['alg'] != 'RS256') return null;
      final key = (await keys())[head['kid']];
      if (key == null) return null;
      final signer = RSASigner(SHA256Digest(), '0609608648016503040201')..init(false, PublicKeyParameter<RSAPublicKey>(key));
      final ok = signer.verifySignature(Uint8List.fromList(utf8.encode('${parts[0]}.${parts[1]}')), RSASignature(_b64(parts[2])));
      if (!ok) return null;
      final t = now().millisecondsSinceEpoch ~/ 1000;
      if (body['aud'] != projectId) return null;
      if (body['iss'] != 'https://securetoken.google.com/$projectId') return null;
      if ((body['exp'] as num?) == null || (body['exp'] as num) < t) return null;
      if ((body['iat'] as num? ?? t + 999) > t + 300) return null;
      final sub = body['sub'];
      return sub is String && sub.isNotEmpty ? sub : null;
    } catch (_) {
      return null;
    }
  }

  static Uint8List _b64(String s) => base64Url.decode(base64Url.normalize(s));
}

/// Google's current signing keys for Firebase ID tokens (JWK), cached for
/// the time Google says.
class _GoogleKeys {
  Map<String, RSAPublicKey> _keys = {};
  DateTime _until = DateTime.fromMillisecondsSinceEpoch(0);

  Future<Map<String, RSAPublicKey>> get() async {
    if (DateTime.now().isBefore(_until) && _keys.isNotEmpty) return _keys;
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await c.getUrl(Uri.parse('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final j = jsonDecode(body) as Map<String, Object?>;
      _keys = {
        for (final k in (j['keys'] as List).cast<Map<String, Object?>>())
          k['kid'] as String: RSAPublicKey(_int(k['n'] as String), _int(k['e'] as String)),
      };
      final maxAge = RegExp(r'max-age=(\d+)').firstMatch(res.headers.value('cache-control') ?? '')?.group(1);
      _until = DateTime.now().add(Duration(seconds: int.tryParse(maxAge ?? '') ?? 3600));
      return _keys;
    } finally {
      c.close(force: true);
    }
  }

  static BigInt _int(String b64) =>
      FirebaseTokens._b64(b64).fold(BigInt.zero, (a, x) => (a << 8) | BigInt.from(x));
}
