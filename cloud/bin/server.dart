import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:rieki_cloud/server.dart';
import 'package:shelf/shelf_io.dart' as io;

/// Settings from the environment (the service's env file on the server):
/// RIEKI_CLOUD_PORT, RIEKI_DB_HOST, RIEKI_DB_PORT, RIEKI_DB_NAME,
/// RIEKI_DB_USER, RIEKI_DB_PASSWORD. Listens on 127.0.0.1 only: nginx and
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
  final handler = buildHandler(dbCheck: () async => (await db.execute('SELECT 1')).isNotEmpty);
  final port = int.parse(env['RIEKI_CLOUD_PORT'] ?? '47400');
  final server = await io.serve(handler, InternetAddress.loopbackIPv4, port);
  stdout.writeln('rieki-cloud $cloudVersion on 127.0.0.1:${server.port}');
}
