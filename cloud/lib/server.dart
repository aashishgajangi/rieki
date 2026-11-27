import 'dart:convert';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'schema.dart';

const cloudVersion = '0.1.0';

/// Is the database there? Null in tests without a database.
typedef DbCheck = Future<bool> Function();

/// The cloud's HTTP routes (docs/10-cloud.md). Step 1: health only.
Handler buildHandler({DbCheck? dbCheck}) {
  final r = Router()
    ..get('/health', (Request req) async {
      var db = false;
      try {
        db = dbCheck == null ? false : await dbCheck();
      } catch (_) {}
      return Response(
        db || dbCheck == null ? 200 : 503,
        body: jsonEncode({'ok': db || dbCheck == null, 'version': cloudVersion, 'db': db}),
        headers: {'content-type': 'application/json', 'cache-control': 'no-store'},
      );
    });
  return const Pipeline().addMiddleware(_noCache()).addHandler(r.call);
}

Middleware _noCache() => (inner) => (req) async {
      final res = await inner(req);
      return res.change(headers: {'x-content-type-options': 'nosniff'});
    };

/// Brings the database to the latest schema (each step once).
Future<void> migrate(Connection db) async {
  await db.execute('CREATE TABLE IF NOT EXISTS schema_version (v int NOT NULL)');
  final rows = await db.execute('SELECT v FROM schema_version');
  var v = rows.isEmpty ? 0 : rows.first.first as int;
  if (rows.isEmpty) await db.execute('INSERT INTO schema_version (v) VALUES (0)');
  for (; v < schemaSteps.length; v++) {
    await db.runTx((tx) async {
      for (final stmt in schemaSteps[v].split(';').map((x) => x.trim()).where((x) => x.isNotEmpty)) {
        await tx.execute(stmt);
      }
      await tx.execute(Sql.named('UPDATE schema_version SET v = @v'), parameters: {'v': v + 1});
    });
  }
}
