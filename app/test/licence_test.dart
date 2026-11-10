import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/pro/licence.dart';

// A licence file signed by tool/licence.dart opens; any change is refused.
void main() {
  final path = Platform.environment['LICENCE_FILE'];

  test('a real licence opens; an edited one is refused', () {
    if (path == null) return; // run with LICENCE_FILE=… (needs the private key to make one)
    final text = File(path).readAsStringSync();
    final l = readLicence(text);
    expect(l.business, 'Test Bakers');
    expect(l.devices, 3);
    expect(l.until, DateTime(2027, 11, 10));
    final edited = text.replaceFirst('2027-11-10', '2099-11-10');
    expect(() => readLicence(edited), throwsA(isA<LicenceError>()));
  });

  test('junk and damaged files are refused with a plain reason', () {
    expect(() => readLicence('hello'), throwsA(isA<LicenceError>()));
    expect(
      () => readLicence(jsonEncode({'rieki_licence': '{}', 'sig': base64Encode(List.filled(64, 1))})),
      throwsA(isA<LicenceError>()),
    );
    expect(() => readLicence(jsonEncode({'rieki_licence': '{}', 'sig': 'AAAA'})), throwsA(isA<LicenceError>()));
  });
}
