import 'package:drift/drift.dart' show Value;
import 'package:rieki_core/rieki_core.dart';

import '../data/db.dart';
import '../data/store.dart';
import 'licence.dart';

/// Rieki Pro for this book (docs/06-strategy.md). The record lives in the
/// book, so a helper gets the main device's Pro through sync.
class ProService {
  final RiekiStore store;
  ProService(this.store);
  AppDatabase get db => store.db;

  /// Licence days run to the end of their last day.
  static DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);

  Future<void> _save({
    required String source,
    required DateTime until,
    required int devices,
    String business = '',
    String licenceId = '',
    String raw = '',
  }) async {
    final cur = store.proRecord;
    // Never shorten Pro: keep whichever lasts longer.
    if (cur != null && cur.proUntil.isAfter(until) && cur.source != source) return;
    await db.into(db.proLicence).insertOnConflictUpdate(
      ProLicenceCompanion.insert(
        id: const Value(1),
        source: source,
        proUntil: until,
        devices: devices,
        business: Value(business),
        licenceId: Value(licenceId),
        raw: Value(raw),
        lastSeen: Value(cur?.lastSeen),
      ),
    );
  }

  /// Opens a licence file; returns it, or throws [LicenceError].
  Future<Licence> applyLicence(String text) async {
    final l = readLicence(text);
    final until = endOfDay(l.until);
    if (until.isBefore(DateTime.now())) throw LicenceError('This licence ended on ${l.until.day}/${l.until.month}/${l.until.year}.');
    await _save(source: 'licence', until: until, devices: l.devices, business: l.business, licenceId: l.id, raw: text);
    return l;
  }

  /// The Play Store app confirmed an active subscription just now.
  Future<void> confirmPlay({DateTime? now}) =>
      _save(source: 'play', until: (now ?? DateTime.now()).add(playConfirmationValid), devices: proDevices);

  /// Remember the latest time Rieki ran on this book (clock-back guard).
  Future<void> touch({DateTime? now}) async {
    final cur = store.proRecord;
    final t = now ?? DateTime.now();
    if (cur == null || (cur.lastSeen != null && !t.isAfter(cur.lastSeen!))) return;
    await (db.update(db.proLicence)..where((p) => p.id.equals(1))).write(ProLicenceCompanion(lastSeen: Value(t)));
  }

  // ---------- bill reads on Free ----------

  String get _readsKey => 'billreads:${monthKey(DateTime.now())}';

  Future<int> billReadsUsed() async =>
      (await (db.select(db.counters)..where((c) => c.key.equals(_readsKey))).getSingleOrNull())?.value ?? 0;

  /// Reads left this month (null = unlimited, Pro).
  Future<int?> billReadsLeft() async => billReadsLeftFor(store.pro, await billReadsUsed());

  Future<void> countBillRead() async {
    final used = await billReadsUsed();
    await db.into(db.counters).insertOnConflictUpdate(CountersCompanion.insert(key: _readsKey, value: used + 1));
  }
}

int? billReadsLeftFor(ProStatus s, int used) => billReadsLeft(s, used);
