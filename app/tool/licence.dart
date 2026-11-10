// ignore_for_file: avoid_print
// Rieki Pro licence files — Gajangi only. Run from app/:
import 'dart:typed_data';
//   dart run tool/licence.dart keygen
//       makes ~/.rieki-signing/licence-key.json (KEEP SECRET, back it up) and
//       prints the public key to put in lib/pro/licence.dart.
//   dart run tool/licence.dart issue "Business name" 2027-11-10 [devices=3] [out.rieki-licence]
// Never commit the key file.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:pointycastle/export.dart';
import 'package:rieki/pro/licence.dart';

String _hex(BigInt v, int len) => v.toRadixString(16).padLeft(len * 2, '0');

File _keyFile() => File('${Platform.environment['HOME']}/.rieki-signing/licence-key.json');

void main(List<String> args) {
  if (args.isEmpty) return print('usage: keygen | issue "Business" YYYY-MM-DD [devices] [out]');
  if (args.first == 'keygen') {
    final f = _keyFile();
    if (f.existsSync()) return print('Key already exists at ${f.path} — not replacing it.');
    final rnd = FortunaRandom()..seed(KeyParameter(Uint8List.fromList(List.generate(32, (_) => Random.secure().nextInt(256)))));
    final gen = ECKeyGenerator()..init(ParametersWithRandom(ECKeyGeneratorParameters(ECCurve_secp256r1()), rnd));
    final pair = gen.generateKeyPair();
    final d = (pair.privateKey as ECPrivateKey).d!;
    final q = (pair.publicKey as ECPublicKey).Q!;
    final pub = '04${_hex(q.x!.toBigInteger()!, 32)}${_hex(q.y!.toBigInteger()!, 32)}';
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(jsonEncode({'d': _hex(d, 32), 'public': pub}));
    Process.runSync('chmod', ['600', f.path]);
    print('Saved ${f.path}\npublic key: $pub');
    return;
  }
  if (args.first == 'issue' && args.length >= 3) {
    final key = jsonDecode(_keyFile().readAsStringSync()) as Map<String, Object?>;
    final now = DateTime.now();
    final id = 'RK-${now.millisecondsSinceEpoch.toRadixString(36).toUpperCase()}';
    final l = Licence(id, args[1], args.length > 3 ? int.parse(args[3]) : 3, DateTime.parse(args[2]), now);
    final text = signLicence(l, key['d'] as String);
    readLicence(text, publicKey: key['public'] as String); // self-check
    final out = args.length > 4 ? args[4] : 'rieki-pro-${args[1].replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')}.rieki-licence';
    File(out).writeAsStringSync(text);
    print('Licence $id for ${args[1]}, ${l.devices} devices, until ${args[2]} → $out');
    return;
  }
  print('usage: keygen | issue "Business" YYYY-MM-DD [devices] [out]');
}
