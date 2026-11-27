import 'dart:convert';

import 'package:rieki_cloud/schema.dart';
import 'package:rieki_cloud/server.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  Future<(int, Map<String, Object?>)> health(DbCheck? check) async {
    final res = await buildHandler(dbCheck: check)(Request('GET', Uri.parse('http://x/health')));
    return (res.statusCode, jsonDecode(await res.readAsString()) as Map<String, Object?>);
  }

  test('health: ok with the database; 503 when it does not answer', () async {
    final (ok, okBody) = await health(() async => true);
    expect(ok, 200);
    expect(okBody, {'ok': true, 'version': cloudVersion, 'db': true});
    final (code, body) = await health(() async => throw StateError('down'));
    expect(code, 503);
    expect(body['db'], false);
  });

  test('unknown paths are 404', () async {
    final res = await buildHandler()(Request('GET', Uri.parse('http://x/secret')));
    expect(res.statusCode, 404);
  });

  test('every table carries the business id', () {
    final sql = schemaSteps.join('\n');
    for (final t in RegExp(r'CREATE TABLE (\w+) \(([^;]*?)\);', dotAll: true).allMatches(sql)) {
      final name = t[1]!;
      if (name == 'businesses') continue;
      expect(t[2], contains('business_id'), reason: name);
    }
  });
}
