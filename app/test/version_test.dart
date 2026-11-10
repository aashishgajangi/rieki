import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/version.dart';

void main() {
  test('About shows the same version as pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.trim(), 'version: $appVersion+$appBuild');
  });
}
