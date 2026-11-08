import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';

/// The app ID changed to com.gajangi.rieki: desktop data in the old
/// folder must move to the new one once, and nothing may be overwritten.
void main() {
  late Directory root, oldDir, newDir;
  setUp(() {
    root = Directory.systemTemp.createTempSync('rieki_folder');
    oldDir = Directory('${root.path}/in.rieki.rieki')..createSync();
    newDir = Directory('${root.path}/com.gajangi.rieki')..createSync();
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('old Linux folder is found next to the new one', () {
    expect(oldDataFolders(newDir).map((d) => d.path), contains(oldDir.path));
  });

  test('database, WAL and backups move across', () {
    File('${oldDir.path}/rieki.sqlite').writeAsStringSync('db');
    File('${oldDir.path}/rieki.sqlite-wal').writeAsStringSync('wal');
    Directory('${oldDir.path}/backups').createSync();
    File('${oldDir.path}/backups/b1.sqlite').writeAsStringSync('b1');
    expect(moveOldDataFolder(oldDir, newDir), isTrue);
    expect(File('${newDir.path}/rieki.sqlite').readAsStringSync(), 'db');
    expect(File('${newDir.path}/rieki.sqlite-wal').readAsStringSync(), 'wal');
    expect(File('${newDir.path}/backups/b1.sqlite').readAsStringSync(), 'b1');
    expect(File('${oldDir.path}/rieki.sqlite').existsSync(), isFalse);
  });

  test('never overwrites data already in the new folder', () {
    File('${oldDir.path}/rieki.sqlite').writeAsStringSync('old');
    File('${newDir.path}/rieki.sqlite').writeAsStringSync('new');
    expect(moveOldDataFolder(oldDir, newDir), isFalse);
    expect(File('${newDir.path}/rieki.sqlite').readAsStringSync(), 'new');
    expect(File('${oldDir.path}/rieki.sqlite').readAsStringSync(), 'old');
  });

  test('nothing to move when the old folder has no database', () {
    File('${oldDir.path}/other.txt').writeAsStringSync('x');
    expect(moveOldDataFolder(oldDir, newDir), isFalse);
    expect(File('${newDir.path}/other.txt').existsSync(), isFalse);
  });
}
