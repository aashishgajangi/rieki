import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Encrypted, tamper-proof messages between paired devices: AES-256-GCM,
/// a fresh 12-byte nonce per message, and a label bound in as associated
/// data so a message for one purpose can't be replayed as another.
Uint8List randomBytes(int n) {
  final r = Random.secure();
  return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
}

class SealError implements Exception {
  @override
  String toString() => 'The message could not be opened (wrong key or changed on the way).';
}

GCMBlockCipher _gcm(bool forSealing, Uint8List key, Uint8List nonce, String label) => GCMBlockCipher(AESEngine())
  ..init(forSealing, AEADParameters(KeyParameter(key), 128, nonce, Uint8List.fromList(label.codeUnits)));

Uint8List seal(Uint8List key, List<int> plain, String label) {
  final nonce = randomBytes(12);
  final body = _gcm(true, key, nonce, label).process(Uint8List.fromList(plain));
  return Uint8List.fromList([...nonce, ...body]);
}

Uint8List unseal(Uint8List key, List<int> sealed, String label) {
  if (sealed.length < 12 + 16) throw SealError();
  try {
    final bytes = Uint8List.fromList(sealed);
    return _gcm(false, key, bytes.sublist(0, 12), label).process(bytes.sublist(12));
  } on InvalidCipherTextException {
    throw SealError();
  } on ArgumentError {
    throw SealError();
  }
}
