import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import 'db.dart';

/// What a backup file contains (read without opening it in the app).
class BackupInfo {
  final String business;
  final int schema;
  final int items;
  final int sales;
  final int purchases;
  final DateTime? lastActivity;
  BackupInfo(this.business, this.schema, this.items, this.sales, this.purchases, this.lastActivity);
}

class BackupError implements Exception {
  final String message;
  BackupError(this.message);
  @override
  String toString() => message;
}

/// Backups: consistent snapshots via SQLite `VACUUM INTO`, automatic daily
/// copies on the device, sharing to WhatsApp/Drive/email, and safe restore.
class BackupService {
  final AppDatabase db;
  BackupService(this.db);

  static const keepAuto = 7;

  static Future<Directory> backupDir() async {
    final d = Directory('${(await getApplicationSupportDirectory()).path}/${AppDatabase.backupFolderName}');
    await d.create(recursive: true);
    return d;
  }

  static Future<File> _metaFile() async => File('${(await backupDir()).path}/meta.json');

  static Future<Map<String, dynamic>> _meta() async {
    try {
      final f = await _metaFile();
      return f.existsSync() ? jsonDecode(await f.readAsString()) as Map<String, dynamic> : {};
    } catch (_) {
      return {};
    }
  }

  static Future<void> _setMeta(String key, String value) async {
    final m = await _meta();
    m[key] = value;
    await (await _metaFile()).writeAsString(jsonEncode(m));
  }

  /// When a backup was last shared off the device (null = never).
  static Future<DateTime?> lastShared() async => DateTime.tryParse('${(await _meta())['lastShared'] ?? ''}');
  static Future<void> markShared() => _setMeta('lastShared', DateTime.now().toIso8601String());

  static String _stamp(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}'
      '_${t.hour.toString().padLeft(2, '0')}${t.minute.toString().padLeft(2, '0')}';

  /// Writes a consistent copy of the whole database to [target].
  Future<File> snapshotTo(File target) async {
    if (target.existsSync()) target.deleteSync();
    final escaped = target.path.replaceAll("'", "''");
    await db.customStatement("VACUUM INTO '$escaped'");
    return target;
  }

  /// A named backup file ready to share, e.g. rieki-Nisargalahari-2026-11-07_2310.rieki
  Future<File> makeShareable(String businessName) async {
    final safe = businessName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
    final dir = await getTemporaryDirectory();
    return snapshotTo(File('${dir.path}/rieki-${safe.isEmpty ? 'backup' : safe}-${_stamp(DateTime.now())}.rieki'));
  }

  /// Once a day: keep the last [keepAuto] automatic copies on the device.
  Future<File?> autoBackupIfDue() async {
    final dir = await backupDir();
    final today = _stamp(DateTime.now()).substring(0, 10);
    final existing = autoBackups(dir);
    if (existing.any((f) => f.uri.pathSegments.last.contains(today))) return null;
    final f = await snapshotTo(File('${dir.path}/auto-${_stamp(DateTime.now())}.rieki'));
    final all = autoBackups(dir);
    for (final old in all.skip(keepAuto)) {
      old.deleteSync();
    }
    return f;
  }

  /// All copies kept on this device (automatic + safety copies), newest first.
  static List<File> localCopies(Directory dir) =>
      dir.listSync().whereType<File>().where((f) => f.path.endsWith('.rieki')).toList()
        ..sort((a, b) => _sortKey(b).compareTo(_sortKey(a)));

  static String _sortKey(File f) => f.uri.pathSegments.last.replaceAll(RegExp(r'^(auto|before-restore)-'), '');

  /// Automatic backups, newest first.
  static List<File> autoBackups(Directory dir) =>
      dir.listSync().whereType<File>().where((f) => f.uri.pathSegments.last.startsWith('auto-')).toList()
        ..sort((a, b) => b.path.compareTo(a.path));

  /// Reads a backup file without touching the current data.
  static BackupInfo inspect(File f, {required int currentSchema}) {
    if (!f.existsSync()) throw BackupError('File not found');
    final head = f.openSync()..setPositionSync(0);
    final magic = utf8.decode(head.readSync(15), allowMalformed: true);
    head.closeSync();
    if (magic != 'SQLite format 3') throw BackupError('This is not a Rieki backup file.');
    final d = sql.sqlite3.open(f.path, mode: sql.OpenMode.readOnly);
    try {
      final schema = d.select('PRAGMA user_version').first.values.first as int;
      if (schema > currentSchema) {
        throw BackupError('This backup is from a newer Rieki version. Update the app first, then restore.');
      }
      final tables = d.select("SELECT name FROM sqlite_master WHERE type='table'").map((r) => r['name']).toSet();
      if (!tables.contains('businesses') || !tables.contains('items')) {
        throw BackupError('This file does not contain Rieki data.');
      }
      int count(String t) => tables.contains(t) ? d.select('SELECT COUNT(*) AS c FROM $t').first['c'] as int : 0;
      final name = d.select('SELECT name FROM businesses LIMIT 1');
      DateTime? last;
      if (tables.contains('stock_movements')) {
        final r = d.select('SELECT MAX(at) AS m FROM stock_movements').first['m'];
        if (r is int) last = DateTime.fromMillisecondsSinceEpoch(r * 1000);
      }
      final ok = d.select('PRAGMA integrity_check').first.values.first;
      if (ok != 'ok') throw BackupError('This backup file is damaged ($ok).');
      return BackupInfo(
        name.isEmpty ? '(no business set up)' : '${name.first['name']}',
        schema,
        count('items'),
        count('sales'),
        count('purchase_bills'),
        last,
      );
    } finally {
      d.close();
    }
  }

  /// Replaces the database file with [backup]. The caller must have closed
  /// the database first. A safety copy of the current data was made before.
  static Future<void> replaceDatabaseFile(File backup) async {
    final path = await AppDatabase.databaseFilePath();
    for (final s in ['-wal', '-shm', '-journal']) {
      final f = File('$path$s');
      if (f.existsSync()) f.deleteSync();
    }
    await backup.copy(path);
  }

  /// Safety copy of the current data before a restore.
  Future<File> safetyCopy() async =>
      snapshotTo(File('${(await backupDir()).path}/before-restore-${_stamp(DateTime.now())}.rieki'));
}
