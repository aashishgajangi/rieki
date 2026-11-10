import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Rieki Pro licence files (for Windows/Linux buyers, or issued by hand).
/// The file holds the licence as JSON text and an ECDSA P-256 / SHA-256
/// signature made with Gajangi's private key (kept in ~/.rieki-signing, made
/// by app/tool/licence.dart). The app checks it offline with [publicKeyHex];
/// editing a single character breaks the signature.
const publicKeyHex =
    '043848982ca054bc5af4066e68590411f58156a573fffacd83987a9dd1b8e7a22f'
    'e866d49b52d5fcf946d2d592388109268627137801ab04b5be7eca7a1aff99f7';

class Licence {
  final String id;
  final String business;
  final int devices;
  final DateTime until; // last day included
  final DateTime issued;
  Licence(this.id, this.business, this.devices, this.until, this.issued);

  Map<String, Object?> toJson() => {
    'v': 1,
    'id': id,
    'business': business,
    'devices': devices,
    'until': _day(until),
    'issued': _day(issued),
  };

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class LicenceError implements Exception {
  final String message;
  LicenceError(this.message);
  @override
  String toString() => message;
}

final _curve = ECCurve_secp256r1();

ECDSASigner _signer() => ECDSASigner(SHA256Digest(), HMac(SHA256Digest(), 64));

BigInt _int(List<int> b) => b.fold(BigInt.zero, (a, x) => (a << 8) | BigInt.from(x));

Uint8List _bytes(BigInt v, int len) {
  final out = Uint8List(len);
  for (var i = len - 1; i >= 0; i--) {
    out[i] = (v & BigInt.from(0xff)).toInt();
    v = v >> 8;
  }
  return out;
}

Uint8List _hex(String h) => Uint8List.fromList([for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16)]);

ECPublicKey publicKeyFrom(String hex) {
  final b = _hex(hex);
  return ECPublicKey(_curve.curve.decodePoint(b), _curve);
}

/// Signs [l] with private scalar [d] (hex). Used only by tool/licence.dart.
String signLicence(Licence l, String dHex) {
  final payload = jsonEncode(l.toJson());
  final s = _signer()..init(true, PrivateKeyParameter<ECPrivateKey>(ECPrivateKey(_int(_hex(dHex)), _curve)));
  final sig = s.generateSignature(Uint8List.fromList(utf8.encode(payload))) as ECSignature;
  return const JsonEncoder.withIndent('  ').convert({
    'rieki_licence': payload,
    'sig': base64Encode([..._bytes(sig.r, 32), ..._bytes(sig.s, 32)]),
  });
}

/// Reads and checks a licence file. Throws [LicenceError] with a plain reason.
Licence readLicence(String text, {String publicKey = publicKeyHex}) {
  Map<String, Object?> file;
  try {
    file = jsonDecode(text.trim()) as Map<String, Object?>;
  } catch (_) {
    throw LicenceError('This is not a Rieki licence file.');
  }
  final payload = file['rieki_licence'];
  final sig = file['sig'];
  if (payload is! String || sig is! String) throw LicenceError('This is not a Rieki licence file.');
  final raw = base64Decode(sig);
  if (raw.length != 64) throw LicenceError('This licence file is damaged.');
  final v = _signer()..init(false, PublicKeyParameter<ECPublicKey>(publicKeyFrom(publicKey)));
  final ok = v.verifySignature(
    Uint8List.fromList(utf8.encode(payload)),
    ECSignature(_int(raw.sublist(0, 32)), _int(raw.sublist(32))),
  );
  if (!ok) throw LicenceError('This licence file was changed or is not from Gajangi Technologies.');
  final j = jsonDecode(payload) as Map<String, Object?>;
  return Licence(
    j['id'] as String,
    j['business'] as String? ?? '',
    j['devices'] as int? ?? 3,
    DateTime.parse(j['until'] as String),
    DateTime.parse(j['issued'] as String),
  );
}
