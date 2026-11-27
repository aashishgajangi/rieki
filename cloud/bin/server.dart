import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:rieki_cloud/admin.dart';
import 'package:rieki_cloud/api.dart';
import 'package:rieki_cloud/firebase_token.dart';
import 'package:rieki_cloud/server.dart';
import 'package:rieki_cloud/stats.dart';
import 'package:rieki_cloud/store.dart';
import 'package:shelf/shelf.dart' show Response;
import 'package:shelf/shelf_io.dart' as io;

/// Settings from the environment (the service's env file on the server):
/// RIEKI_CLOUD_PORT, RIEKI_DB_HOST, RIEKI_DB_PORT, RIEKI_DB_NAME,
/// RIEKI_DB_USER, RIEKI_DB_PASSWORD, RIEKI_DATA_DIR, RIEKI_FIREBASE_PROJECT;
/// admin (admin.rieki.app) when set: RIEKI_ADMIN_PASSWORD_HASH,
/// RIEKI_ADMIN_TOTP, RIEKI_ADMIN_PORT. Listens on 127.0.0.1 only: nginx and
/// Cloudflare are in front.
Future<void> main() async {
  final env = Platform.environment;
  final endpoint = Endpoint(
    host: env['RIEKI_DB_HOST'] ?? '127.0.0.1',
    port: int.parse(env['RIEKI_DB_PORT'] ?? '5432'),
    database: env['RIEKI_DB_NAME'] ?? 'rieki_cloud',
    username: env['RIEKI_DB_USER'] ?? 'rieki_cloud',
    password: env['RIEKI_DB_PASSWORD'],
  );
  final settings = const ConnectionSettings(sslMode: SslMode.disable);
  final db = await Connection.open(endpoint, settings: settings);
  await migrate(db);
  final listener = await Connection.open(endpoint, settings: settings);
  final data = Directory(env['RIEKI_DATA_DIR'] ?? '/var/www/rieki-cloud/data');
  final store = PgStore(db, listener, data);
  final tokens = FirebaseTokens(env['RIEKI_FIREBASE_PROJECT'] ?? 'kazesend-1ebd9');
  final stats = ServerStats();
  final handler = buildHandler(
    dbCheck: () async => (await db.execute('SELECT 1')).isNotEmpty,
    api: CloudApi(store, tokens),
    stats: stats,
  );
  final port = int.parse(env['RIEKI_CLOUD_PORT'] ?? '47400');
  final server = await io.serve(handler, InternetAddress.loopbackIPv4, port);
  stdout.writeln('rieki-cloud $cloudVersion on 127.0.0.1:${server.port}');
  // The admin: its own port (admin.rieki.app only), only with a login set up
  // (tool/cloud_admin_setup.sh).
  final hash = env['RIEKI_ADMIN_PASSWORD_HASH'] ?? '', totp = env['RIEKI_ADMIN_TOTP'] ?? '';
  final adminPort = int.parse(env['RIEKI_ADMIN_PORT'] ?? '47401');
  if (hash.isNotEmpty && totp.isNotEmpty) {
    final admin = AdminSite(store, AdminAuth(hash, unbase32(totp)), stats, dataDir: data);
    final a = await io.serve(admin.handler, InternetAddress.loopbackIPv4, adminPort);
    stdout.writeln('rieki-cloud admin on 127.0.0.1:${a.port}');
  } else {
    // No login yet: say so plainly instead of a gateway error.
    await io.serve(
      (_) => Response(503, body: notSetUpPage, headers: {'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store', 'x-robots-tag': 'noindex'}),
      InternetAddress.loopbackIPv4,
      adminPort,
    );
    stdout.writeln('rieki-cloud admin: no login set (tool/cloud_admin_setup.sh)');
  }
}
