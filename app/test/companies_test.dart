import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/companies.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki_core/rieki_core.dart';

// docs/11-companies.md: each company its own book; the list survives restarts.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('rieki_companies');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
  });
  tearDown(() {
    AppDatabase.bookFileName = 'rieki.sqlite';
    AppDatabase.backupFolderName = 'backups';
    dir.deleteSync(recursive: true);
  });

  test('no list yet: one company, today\'s book; add, switch, saved across restarts', () async {
    final c = await Companies.load(dir);
    expect(c.list.single.file, 'rieki.sqlite');
    expect(c.current.backupFolder, 'backups');
    final second = await c.add();
    expect(second.file, 'rieki-${second.id}.sqlite');
    expect(second.backupFolder, 'backups-${second.id}');
    await c.select(second.id);
    await c.rename(second.id, 'Second Shop');
    final again = await Companies.load(dir);
    expect(again.list.length, 2);
    expect(again.current.name, 'Second Shop');
    // A company left before setup is forgotten; the first never is.
    final third = await again.add();
    await again.forgetEmpty(third.id, dir);
    await again.forgetEmpty(Companies.firstId, dir);
    expect(again.list.map((x) => x.id), [Companies.firstId, second.id]);
  });

  test('each company is its own book file: nothing is shared', () async {
    final c = await Companies.load(dir);
    final second = await c.add();
    Future<String?> businessIn(Company co, {String? set}) async {
      AppDatabase.bookFileName = co.file;
      final db = AppDatabase();
      if (set != null) {
        await db.saveBusiness(BusinessesCompanion.insert(name: set, type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'));
      }
      final b = await db.select(db.businesses).getSingleOrNull();
      await db.close();
      return b?.name;
    }

    expect(await businessIn(c.list.first, set: 'Nisargalahari Foods'), 'Nisargalahari Foods');
    expect(await businessIn(second), isNull); // a new company starts empty
    expect(await businessIn(second, set: 'Second Shop'), 'Second Shop');
    expect(await businessIn(c.list.first), 'Nisargalahari Foods'); // untouched
    expect(File('${dir.path}/rieki.sqlite').existsSync(), isTrue);
    expect(File('${dir.path}/rieki-${second.id}.sqlite').existsSync(), isTrue);
  });
}
