import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Several companies in one Rieki (docs/11-companies.md): each is its own
/// book file; `companies.json` in the data folder lists them and which is
/// open. No file = one company, the book `rieki.sqlite` (older installs).
class Company {
  final String id;
  String name;
  final String file;
  Company(this.id, this.name, this.file);

  /// Backups of this company (the first keeps the old folder name).
  String get backupFolder => id == Companies.firstId ? 'backups' : 'backups-$id';

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'file': file};
}

class Companies {
  static const firstId = 'main';
  final File _file;
  final List<Company> list;
  String currentId;
  Companies._(this._file, this.list, this.currentId);

  Company get current => list.firstWhere((c) => c.id == currentId, orElse: () => list.first);

  /// One company, today's book — until [load] reads the real list.
  factory Companies.defaults(Directory dataDir) =>
      Companies._(File('${dataDir.path}/companies.json'), [Company(firstId, '', 'rieki.sqlite')], firstId);

  /// Reads `companies.json` in [dataDir] (or starts with today's book).
  static Future<Companies> load(Directory dataDir) async {
    final f = File('${dataDir.path}/companies.json');
    if (f.existsSync()) {
      try {
        final j = jsonDecode(await f.readAsString()) as Map<String, Object?>;
        final list = [
          for (final c in (j['list'] as List).cast<Map<String, Object?>>())
            Company(c['id'] as String, c['name'] as String? ?? '', c['file'] as String),
        ];
        if (list.isNotEmpty) return Companies._(f, list, j['current'] as String? ?? list.first.id);
      } catch (_) {
        // Unreadable: fall back to today's book (nothing is deleted).
      }
    }
    return Companies._(f, [Company(firstId, '', 'rieki.sqlite')], firstId);
  }

  Future<void> save() async {
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(jsonEncode({'current': currentId, 'list': [for (final c in list) c.toJson()]}), flush: true);
    await tmp.rename(_file.path);
  }

  /// A new, empty company (its book is made when it is first opened).
  Future<Company> add() async {
    final r = Random.secure();
    String id;
    do {
      id = [for (var i = 0; i < 4; i++) r.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
    } while (list.any((c) => c.id == id));
    final c = Company(id, '', 'rieki-$id.sqlite');
    list.add(c);
    await save();
    return c;
  }

  Future<void> select(String id) async {
    if (!list.any((c) => c.id == id)) throw ArgumentError('No company $id');
    currentId = id;
    await save();
  }

  /// Keeps the list's names in step with the books' business names.
  Future<void> rename(String id, String name) async {
    final c = list.firstWhere((c) => c.id == id);
    if (c.name == name) return;
    c.name = name;
    await save();
  }

  /// Removes a company that never got set up (setup left half-way).
  Future<void> forgetEmpty(String id, Directory dataDir) async {
    if (id == firstId) return;
    final c = list.where((c) => c.id == id).firstOrNull;
    if (c == null || c.name.isNotEmpty) return;
    list.remove(c);
    if (currentId == id) currentId = list.first.id;
    await save();
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      final f = File('${dataDir.path}/${c.file}$suffix');
      if (f.existsSync()) await f.delete();
    }
  }
}
