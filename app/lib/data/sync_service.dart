import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'production_service.dart';
import 'purchase_returns_service.dart';
import 'returns_service.dart';
import 'sales_service.dart';
import 'stock_service.dart';
import 'store.dart';

/// Wi-Fi sync (docs/07-sync-design.md). On a helper, every posting is also
/// kept in the outbox as the original entry; changes to items, recipes,
/// people, settings and expenses are noted by database triggers
/// ([AppDatabase.syncTriggers]). The main device replays all of it through
/// the normal services, so every check and costing rule runs once, on the
/// book of record.
///
/// Records created on the helper get new ids on main; [replay] keeps a map
/// per table (helper id → main id) while it works through one outbox.
class SyncService {
  final AppDatabase db;
  final RiekiStore store;
  SyncService(this.db, this.store);

  bool get isHelper => store.device?.role == DeviceRole.helper;

  /// True for the few seconds a hand-over of the main book runs. Saving then
  /// is refused (nothing is written). A normal sync no longer pauses saving
  /// (2026-11-26): [takeInPlace] checks for entries saved meanwhile instead.
  bool paused = false;

  /// On a helper: keep [data] for the main device. Call inside the same
  /// transaction as the posting. [lines]: (table, parent column, parent id)
  /// whose line ids are sent too, so later returns can point at them.
  Future<void> record(String kind, Map<String, Object?> data, {String docNo = '', (String, String, int)? lines}) async {
    if (paused) throw SyncBusy();
    if (!isHelper) return;
    if (lines != null) data['lineIds'] = await _ids(lines.$1, lines.$2, lines.$3);
    data['_at'] = DateTime.now().millisecondsSinceEpoch;
    // Who made it (docs/09): the main records the same person.
    if (store.currentStaff?.uid case final by?) data['_by'] = by;
    await db.into(db.outbox).insert(OutboxCompanion.insert(kind: kind, payload: jsonEncode(data), docNo: Value(docNo)));
  }

  Future<List<int>> _ids(String table, String col, int id) async => [
    for (final r in await db
        .customSelect('SELECT id FROM $table WHERE $col = ? ORDER BY id', variables: [Variable.withInt(id)])
        .get())
      r.read<int>('id'),
  ];

  /// While a helper's entry is applied: when it really happened there.
  DateTime? _replayAt;

  /// While a helper's entry is applied on the main: that helper's device,
  /// and the person who made it there.
  String? _replayDevice;
  String? _replayBy;

  /// Who made an entry (docs/09): the person logged in here, or — while the
  /// main takes in a helper's entry — the person who made it there.
  String? madeBy() => _replayDevice != null ? _replayBy : store.currentStaff?.uid;

  /// The device an entry is made on (docs/08 D): this one, or the helper
  /// whose entry the main is taking in.
  String? madeOn() => _replayDevice ?? store.device?.deviceId;

  /// Wall-clock time to stamp on stock movements (ms since epoch): now, or
  /// the helper's time while its entry is being taken in (docs R22a).
  int postedAt() => (_replayAt ?? DateTime.now()).millisecondsSinceEpoch;

  static DateTime? _entryAt(Map<String, Object?> d) =>
      d['_at'] == null ? null : DateTime.fromMillisecondsSinceEpoch(d['_at'] as int);

  Future<List<OutboxRow>> pending() => (db.select(db.outbox)..orderBy([(o) => OrderingTerm.asc(o.id)])).get();

  /// The outbox as it is sent: row changes carry the row's current values;
  /// rows made and deleted again on this device are left out.
  Future<List<OutboxRow>> prepare() async {
    final rows = await pending();
    final made = <String>{}, deleted = <String>{}, sent = <String>{};
    // Several changes to one row go as one entry, at the first change's place
    // (later entries may point at it) but under the last change's uid, so an
    // edit made after an earlier sync's lost reply is not skipped as done.
    final uids = <String, List<String>>{};
    for (final o in rows.where((o) => o.kind == 'row')) {
      final p = jsonDecode(o.payload) as Map<String, Object?>;
      final key = '${p['t']}:${p['id']}';
      if (p['op'] == 'insert') made.add(key);
      if (p['op'] == 'delete') deleted.add(key);
      if (p['op'] != 'delete') (uids[key] ??= []).add(o.uid);
    }
    final out = <OutboxRow>[];
    for (final o in rows) {
      if (o.kind != 'row') {
        out.add(o);
        continue;
      }
      final p = jsonDecode(o.payload) as Map<String, Object?>;
      final t = p['t'] as String;
      final key = '$t:${p['id']}';
      if (p['op'] == 'delete') {
        if (!made.contains(key)) out.add(o);
        continue;
      }
      if (sent.contains(key) || (made.contains(key) && deleted.contains(key))) continue;
      final v = await db
          .customSelect('SELECT * FROM $t WHERE id = ?', variables: [Variable.withInt(p['id'] as int)])
          .getSingleOrNull();
      if (v == null) continue;
      sent.add(key);
      // A row first changed here but made on main is an update there.
      if (p['op'] == 'update' && made.contains(key)) p['op'] = 'insert';
      final all = uids[key]!;
      out.add(
        o.copyWith(
          uid: all.last,
          payload: jsonEncode({...p, 'v': v.data, if (all.length > 1) 'also': all.sublist(0, all.length - 1)}),
        ),
      );
    }
    // Permanent ids (docs/08 B): each entry names the records it points at
    // or makes, so the main finds them by uid, not by this device's numbers.
    return [for (final o in out) await _withUids(o)];
  }

  /// Tables whose rows carry a permanent id.
  late final Set<String> _uidTables = {
    for (final t in db.allTables)
      if (t.actualTableName != 'outbox' && t.$columns.any((c) => c.name == 'uid')) t.actualTableName,
  };

  /// The records an entry points at or makes: (table, this device's id).
  Future<List<(String, int)>> _refs(String kind, Map<String, Object?> d) async {
    final out = <(String, int)>[];
    void add(String t, Object? id) {
      if (id is int) out.add((t, id));
    }

    void keys(Object? map, String t) {
      for (final k in (map as Map<String, Object?>? ?? const {}).keys) {
        add(t, int.tryParse(k));
      }
    }

    void lines(String t) {
      for (final id in (d['lineIds'] as List?)?.cast<int>() ?? const <int>[]) {
        add(t, id);
      }
    }

    final draft = d['draft'] as Map<String, Object?>?;
    switch (kind) {
      case 'sale' || 'sale_edit':
        add('sales', d['saleId']);
        add('customers', draft?['customerId']);
        add('sales_channels', draft?['channelId']);
        for (final l in (draft?['lines'] as List? ?? const []).cast<Map<String, Object?>>()) {
          add('items', l['item']);
        }
        lines('sale_lines');
      case 'payment':
        add('customers', d['customerId']);
      case 'purchase' || 'purchase_edit':
        add('purchase_bills', d['billId']);
        add('suppliers', draft?['supplierId']);
        for (final l in (draft?['lines'] as List? ?? const []).cast<Map<String, Object?>>()) {
          add('items', l['itemId']);
        }
        lines('purchase_bill_lines');
      case 'purchase_reverse':
        add('purchase_bills', d['billId']);
      case 'run':
        add('formulas', draft?['formulaId']);
        keys(draft?['actual'], 'formula_lines');
        add('production_runs', d['runId']);
      case 'run_reverse':
        add('production_runs', d['runId']);
      case 'return':
        add('sales', draft?['saleId']);
        keys(draft?['lines'], 'sale_lines');
      case 'purchase_return':
        add('purchase_bills', draft?['billId']);
        keys(draft?['lines'], 'purchase_bill_lines');
      case 'count' || 'write_off':
        add('items', d['itemId']);
      case 'opening':
        for (final l in (d['lines'] as List? ?? const []).cast<Map<String, Object?>>()) {
          add('items', l['itemId']);
        }
      case 'supplier_pay':
        add('suppliers', d['supplierId']);
        add('purchase_bills', d['billId']);
        add('supplier_payments', d['payId']);
      case 'supplier_pay_cancel':
        add('supplier_payments', d['payId']);
      case 'row':
        final t = d['t'] as String;
        add(t, d['id']);
        final v = d['v'] as Map<String, Object?>?;
        if (v != null) {
          for (final e in (await _fkCols(t)).entries) {
            add(e.value, v[e.key]);
          }
        }
    }
    return [for (final r in out) if (_uidTables.contains(r.$1)) r];
  }

  /// The entry with `_uids`: {table: {this device's id: uid}}.
  Future<OutboxRow> _withUids(OutboxRow o) async {
    final d = jsonDecode(o.payload) as Map<String, Object?>;
    final byTable = <String, Set<int>>{};
    for (final (t, id) in await _refs(o.kind, d)) {
      (byTable[t] ??= {}).add(id);
    }
    if (byTable.isEmpty) return o;
    final uids = <String, Map<String, String>>{};
    for (final MapEntry(key: t, value: ids) in byTable.entries) {
      final rows = await db
          .customSelect('SELECT id, uid FROM $t WHERE id IN (${List.filled(ids.length, '?').join(', ')})',
              variables: [for (final id in ids) Variable.withInt(id)])
          .get();
      for (final r in rows) {
        final u = r.read<String?>('uid');
        if (u != null) (uids[t] ??= {})['${r.read<int>('id')}'] = u;
      }
    }
    if (uids.isEmpty) return o;
    return o.copyWith(payload: jsonEncode({...d, '_uids': uids}));
  }

  // ---------- replay on the main device ----------

  /// Applies a helper's (prepared) outbox in order. Each entry is applied
  /// once (keyed by device id + outbox id), so sending the same outbox twice
  /// changes nothing. Entries that cannot be applied are kept in the sync log
  /// with the reason and can be retried after the owner fixes the cause.
  Future<ReplayResult> replay(String fromDevice, List<OutboxRow> rows) async {
    if (isHelper) throw StateError('Only the main device takes in other devices\' records.');
    final result = ReplayResult();
    final ids = <String, Map<int, int>>{};
    for (final row in rows) {
      final key = '$fromDevice:${row.uid}';
      final data = jsonDecode(row.payload) as Map<String, Object?>;
      final also = [for (final u in (data['also'] as List?)?.cast<String>() ?? const <String>[]) '$fromDevice:$u'];
      // Ids given out by entries already taken in (a resend after a lost
      // reply): later entries still point at main's records.
      for (final k in [...also, key]) {
        _merge(ids, await _doneIds(k));
      }
      final alsoUids = (data['also'] as List?)?.cast<String>() ?? const <String>[];
      if (await _done(key)) {
        result.skipped++;
        result.taken.addAll([row.uid, ...alsoUids]);
        continue;
      }
      try {
        final v0 = store.version;
        _replayDevice = fromDevice;
        _replayBy = data['_by'] as String?;
        await db.transaction(() async {
          final puts = _puts = {};
          try {
            await _seedFromUids(data, ids);
            _remap(row.kind, data, ids);
            await _apply(row.kind, data, ids);
            await _adoptUids(data, ids);
          } finally {
            _puts = null;
          }
          await _log(key, row, data, null, ids: puts);
          if (also.isNotEmpty) {
            await (db.delete(db.syncLog)..where((l) => l.key.isIn(also) & l.error.isNotNull())).go();
          }
        });
        await _settled(v0);
        result.applied++;
        result.taken.addAll([row.uid, ...alsoUids]);
        _replayDevice = null;
        _replayBy = null;
      } catch (e) {
        _replayDevice = null;
        _replayBy = null;
        final msg = _message(e);
        await _log(key, row, data, msg);
        result.problems.add('${_label(row)}: $msg');
      }
    }
    return result;
  }

  /// Retries entries that could not be applied earlier.
  Future<ReplayResult> retryProblems() async {
    final result = ReplayResult();
    final rows = await (db.select(db.syncLog)..where((l) => l.error.isNotNull())..orderBy([(l) => OrderingTerm.asc(l.at)])).get();
    for (final r in rows) {
      final data = jsonDecode(r.payload) as Map<String, Object?>;
      try {
        final v0 = store.version;
        final ids = <String, Map<int, int>>{};
        final device = r.key.substring(0, r.key.lastIndexOf(':'));
        _replayDevice = device;
        _replayBy = data['_by'] as String?;
        for (final u in (data['also'] as List?)?.cast<String>() ?? const <String>[]) {
          _merge(ids, await _doneIds('$device:$u'));
        }
        await db.transaction(() async {
          // Logged entries are already remapped; uids still find new records.
          await _apply(r.kind, data, ids);
          await _adoptUids(data, ids);
          await (db.update(db.syncLog)..where((l) => l.key.equals(r.key))).write(
            SyncLogCompanion(error: const Value(null), at: Value(DateTime.now())),
          );
        });
        await _settled(v0);
        result.applied++;
      } catch (e) {
        await (db.update(db.syncLog)..where((l) => l.key.equals(r.key))).write(SyncLogCompanion(error: Value(_message(e))));
        result.problems.add('${r.kind} ${r.docNo}: ${_message(e)}');
      } finally {
        _replayDevice = null;
        _replayBy = null;
      }
    }
    return result;
  }

  Future<List<SyncLogRow>> problems() => (db.select(db.syncLog)..where((l) => l.error.isNotNull())).get();

  /// Main: what it holds back from [device] ("Needs attention"), for the
  /// helper to show too (docs/08 C).
  Future<List<Map<String, String>>> heldFor(String device) async => [
    for (final l in await (db.select(db.syncLog)..where((l) => l.error.isNotNull() & l.key.like('$device:%'))).get())
      {'uid': l.key.substring(device.length + 1), 'kind': l.kind, 'no': l.docNo, 'msg': l.error!},
  ];

  /// Helper: the main's list of what it holds back from this device, kept
  /// here as read-only notices (key `held:<uid>`), replacing the last list.
  Future<void> setHeld(List<Map<String, Object?>> held) => db.transaction(() async {
    await (db.delete(db.syncLog)..where((l) => l.key.like('held:%'))).go();
    for (final h in held) {
      await db.into(db.syncLog).insert(
        SyncLogCompanion.insert(
          key: 'held:${h['uid']}',
          kind: h['kind'] as String? ?? '',
          docNo: Value(h['no'] as String? ?? ''),
          payload: '{}',
          error: Value(h['msg'] as String? ?? ''),
        ),
      );
    }
  });

  /// Drops a problem the owner decided not to take in.
  Future<void> dismissProblem(String key) => (db.delete(db.syncLog)..where((l) => l.key.equals(key))).go();

  Future<bool> _done(String key) async =>
      (await (db.select(db.syncLog)..where((l) => l.key.equals(key) & l.error.isNull())).getSingleOrNull()) != null;

  Future<void> _log(String key, OutboxRow row, Map<String, Object?> data, String? error, {Map<String, Map<int, int>>? ids}) =>
      db
          .into(db.syncLog)
          .insertOnConflictUpdate(
            SyncLogCompanion.insert(
              key: key,
              kind: row.kind,
              docNo: Value(row.docNo),
              payload: jsonEncode(data),
              error: Value(error),
              ids: Value(ids == null || ids.isEmpty ? null : _idsToJson(ids)),
            ),
          );

  /// The ids an entry already taken in gave out (helper id → main id), or
  /// null when it was not taken in.
  Future<Map<String, Map<int, int>>?> _doneIds(String key) async {
    final l = await (db.select(db.syncLog)..where((l) => l.key.equals(key) & l.error.isNull())).getSingleOrNull();
    if (l == null) return null;
    if (l.ids == null) return const {};
    return {
      for (final t in (jsonDecode(l.ids!) as Map<String, Object?>).entries)
        t.key: {for (final e in (t.value as Map<String, Object?>).entries) int.parse(e.key): e.value as int},
    };
  }

  static String _idsToJson(Map<String, Map<int, int>> ids) => jsonEncode({
    for (final t in ids.entries) t.key: {for (final e in t.value.entries) '${e.key}': e.value},
  });

  static void _merge(Map<String, Map<int, int>> into, Map<String, Map<int, int>>? from) {
    for (final t in (from ?? const {}).entries) {
      (into[t.key] ??= {}).addAll(t.value);
    }
  }

  /// The live store refreshes from the database a moment after a write;
  /// the next entry may need it (e.g. a return reads the bill it returns).
  Future<void> _settled(int v0) async {
    for (var i = 0; i < 60 && store.version == v0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await Future<void>.delayed(const Duration(milliseconds: 15));
  }

  static String _label(OutboxRow r) => r.docNo.isEmpty ? _kindName(r.kind) : '${_kindName(r.kind)} ${r.docNo}';

  static String _kindName(String k) => const {
    'sale': 'Bill',
    'sale_edit': 'Bill change',
    'sale_cancel': 'Bill cancel',
    'payment': 'Money received',
    'purchase': 'Purchase',
    'purchase_edit': 'Purchase change',
    'purchase_reverse': 'Purchase reversal',
    'run': 'Batch',
    'run_reverse': 'Batch reversal',
    'return': 'Return',
    'purchase_return': 'Return to supplier',
    'count': 'Stock count',
    'write_off': 'Write-off',
    'opening': 'Opening stock',
    'supplier_pay': 'Supplier payment',
    'supplier_pay_cancel': 'Supplier payment cancel',
    'row': 'Change',
  }[k] ?? k;

  String _message(Object e) => switch (e) {
    InsufficientStock(:final itemId, :final available) =>
      'not enough ${store.nameOf(itemId)} in stock (have ${qtyText(available)})',
    ArgumentError(:final message) => '$message',
    StateError(:final message) => message,
    _ => '$e',
  };

  // ---------- permanent ids (docs/08 B) ----------

  /// Helper's records the main already has, found by uid: their main ids.
  Future<void> _seedFromUids(Map<String, Object?> d, Map<String, Map<int, int>> ids) async {
    final uids = d['_uids'] as Map<String, Object?>?;
    if (uids == null) return;
    for (final MapEntry(key: t, value: m) in uids.entries) {
      if (!_uidTables.contains(t)) continue;
      for (final MapEntry(key: hid, value: uid) in (m as Map<String, Object?>).entries) {
        final row = await db.customSelect('SELECT id FROM $t WHERE uid = ?', variables: [Variable.withString(uid as String)]).getSingleOrNull();
        if (row != null) _put(ids, t, int.parse(hid), row.read<int>('id'));
      }
    }
  }

  /// Records this entry made on the main take the helper's uids, so both
  /// devices name them the same from now on.
  Future<void> _adoptUids(Map<String, Object?> d, Map<String, Map<int, int>> ids) async {
    final uids = d['_uids'] as Map<String, Object?>?;
    if (uids == null) return;
    for (final MapEntry(key: t, value: m) in uids.entries) {
      if (!_uidTables.contains(t)) continue;
      for (final MapEntry(key: hid, value: uid) in (m as Map<String, Object?>).entries) {
        final mainId = ids[t]?[int.parse(hid)];
        if (mainId == null) continue;
        final taken = await db.customSelect('SELECT id FROM $t WHERE uid = ?', variables: [Variable.withString(uid as String)]).getSingleOrNull();
        if (taken != null) continue;
        await db.customStatement('UPDATE $t SET uid = ? WHERE id = ?', [uid, mainId]);
      }
    }
  }

  // ---------- id mapping ----------

  static int? _m(Map<String, Map<int, int>> ids, String table, Object? id) =>
      id == null ? null : (ids[table]?[id as int] ?? id as int);

  /// The ids the entry being applied gives out, kept with it in the sync log.
  Map<String, Map<int, int>>? _puts;

  void _put(Map<String, Map<int, int>> ids, String table, int from, int to) {
    (ids[table] ??= {})[from] = to;
    if (_puts != null) (_puts![table] ??= {})[from] = to;
  }

  void _remap(String kind, Map<String, Object?> d, Map<String, Map<int, int>> ids) {
    int? m(String t, Object? id) => _m(ids, t, id);
    Map<String, Object?> remapKeys(Object? map, String t) => {
      for (final e in (map as Map<String, Object?>).entries) '${m(t, int.parse(e.key))}': e.value,
    };
    final draft = d['draft'] as Map<String, Object?>?;
    switch (kind) {
      case 'sale' || 'sale_edit':
        d['saleId'] = m('sales', d['saleId']);
        draft!['customerId'] = m('customers', draft['customerId']);
        draft['channelId'] = m('sales_channels', draft['channelId']);
        for (final l in (draft['lines'] as List).cast<Map<String, Object?>>()) {
          l['item'] = m('items', l['item']);
        }
      case 'payment':
        d['customerId'] = m('customers', d['customerId']);
      case 'purchase' || 'purchase_edit':
        d['billId'] = kind == 'purchase' ? d['billId'] : m('purchase_bills', d['billId']);
        draft!['supplierId'] = m('suppliers', draft['supplierId']);
        for (final l in (draft['lines'] as List).cast<Map<String, Object?>>()) {
          l['itemId'] = m('items', l['itemId']);
        }
      case 'purchase_reverse':
        d['billId'] = m('purchase_bills', d['billId']);
      case 'run':
        draft!['formulaId'] = m('formulas', draft['formulaId']);
        draft['actual'] = remapKeys(draft['actual'], 'formula_lines');
      case 'run_reverse':
        d['runId'] = m('production_runs', d['runId']);
      case 'return':
        draft!['saleId'] = m('sales', draft['saleId']);
        draft['lines'] = remapKeys(draft['lines'], 'sale_lines');
      case 'purchase_return':
        draft!['billId'] = m('purchase_bills', draft['billId']);
        draft['lines'] = remapKeys(draft['lines'], 'purchase_bill_lines');
      case 'count' || 'write_off':
        d['itemId'] = m('items', d['itemId']);
      case 'opening':
        for (final l in (d['lines'] as List).cast<Map<String, Object?>>()) {
          l['itemId'] = m('items', l['itemId']);
        }
      case 'supplier_pay':
        d['supplierId'] = m('suppliers', d['supplierId']);
        d['billId'] = m('purchase_bills', d['billId']);
      case 'supplier_pay_cancel':
        d['payId'] = m('supplier_payments', d['payId']);
    }
  }

  /// Maps the line ids the helper sent to main's new lines (same order).
  Future<void> _mapLines(Map<String, Map<int, int>> ids, Map<String, Object?> d, String table, String col, int id) async {
    final theirs = (d['lineIds'] as List?)?.cast<int>() ?? const [];
    final ours = await _ids(table, col, id);
    for (var i = 0; i < theirs.length && i < ours.length; i++) {
      _put(ids, table, theirs[i], ours[i]);
    }
  }

  Future<void> _apply(String kind, Map<String, Object?> d, Map<String, Map<int, int>> ids) async {
    final at = _replayAt = _entryAt(d);
    try {
      final seq0 = await store.stock.lastMovementId();
      await _applyKind(kind, d, ids);
      if (at != null) await store.stock.absorbIntoLaterCounts(seq0, at);
    } finally {
      _replayAt = null;
    }
  }

  Future<void> _applyKind(String kind, Map<String, Object?> d, Map<String, Map<int, int>> ids) async {
    DateTime date(String k) => DateTime.parse(d[k] as String);
    switch (kind) {
      case 'row':
        await _applyRow(d, ids);
      case 'sale':
        final no = d['no'] as String;
        final exists = await (db.select(db.sales)..where((s) => s.invoiceNo.equals(no))).getSingleOrNull();
        final id = exists?.id ?? await store.salesSvc.post(saleDraftFromJson(d['draft'] as Map<String, Object?>), number: no);
        if (d['saleId'] != null) _put(ids, 'sales', d['saleId'] as int, id);
        await _mapLines(ids, d, 'sale_lines', 'sale_id', id);
      case 'sale_edit':
        final id = await _saleId(d['no'] as String);
        await store.salesSvc.edit(id, saleDraftFromJson(d['draft'] as Map<String, Object?>), reason: d['reason'] as String? ?? '');
        await _mapLines(ids, d, 'sale_lines', 'sale_id', id);
      case 'sale_cancel':
        final id = await _saleId(d['no'] as String);
        final s = await (db.select(db.sales)..where((x) => x.id.equals(id))).getSingle();
        if (!s.cancelled) await store.salesSvc.cancel(id, reason: d['reason'] as String? ?? '');
      case 'payment':
        await store.salesSvc.receivePayment(
          d['customerId'] as int,
          r(d['amount'])!,
          PayMode.values.byName(d['mode'] as String),
          note: d['note'] as String? ?? '',
          date: date('date'),
        );
      case 'purchase':
        final id = await store.stock.postPurchase(purchaseDraftFromJson(d['draft'] as Map<String, Object?>));
        _put(ids, 'purchase_bills', d['billId'] as int, id);
        await _mapLines(ids, d, 'purchase_bill_lines', 'bill_id', id);
      case 'purchase_edit':
        final id = d['billId'] as int;
        await store.stock.editPurchase(id, purchaseDraftFromJson(d['draft'] as Map<String, Object?>), reason: d['reason'] as String? ?? '');
        await _mapLines(ids, d, 'purchase_bill_lines', 'bill_id', id);
      case 'purchase_reverse':
        await store.stock.reversePurchase(d['billId'] as int, note: d['note'] as String? ?? '');
      case 'run':
        final id = await store.production.post(runDraftFromJson(d['draft'] as Map<String, Object?>));
        _put(ids, 'production_runs', d['runId'] as int, id);
      case 'run_reverse':
        await store.production.reverse(d['runId'] as int);
      case 'return':
        final no = d['no'] as String;
        if ((await (db.select(db.creditNotes)..where((c) => c.noteNo.equals(no))).getSingleOrNull()) != null) return;
        await store.returns.post(returnDraftFromJson(d['draft'] as Map<String, Object?>), number: no);
      case 'purchase_return':
        final no = d['no'] as String;
        if ((await (db.select(db.debitNotes)..where((c) => c.noteNo.equals(no))).getSingleOrNull()) != null) return;
        await store.purchaseReturns.post(purchaseReturnDraftFromJson(d['draft'] as Map<String, Object?>), number: no);
      case 'count':
        await store.stock.recordCount(
          d['itemId'] as int,
          r(d['qty'])!,
          note: d['note'] as String? ?? '',
          countedAt: _entryAt(d),
        );
      case 'write_off':
        final lotId = d['lotId'] as String?;
        final known = lotId != null && (await (db.select(db.lots)..where((l) => l.id.equals(lotId))).getSingleOrNull()) != null;
        await store.stock.writeOff(d['itemId'] as int, r(d['qty'])!, lotId: known ? lotId : null, note: d['note'] as String? ?? '');
      case 'opening':
        await store.stock.postOpeningStock(
          [for (final l in (d['lines'] as List).cast<Map<String, Object?>>()) openingLineFromJson(l)],
          date: date('date'),
        );
      case 'supplier_pay':
        final id = await store.payables.pay(
          d['supplierId'] as int,
          r(d['amount'])!,
          PayMode.values.byName(d['mode'] as String),
          note: d['note'] as String? ?? '',
          date: date('date'),
          billId: d['billId'] as int?,
        );
        _put(ids, 'supplier_payments', d['payId'] as int, id);
      case 'supplier_pay_cancel':
        await store.payables.cancelPayment(d['payId'] as int);
      default:
        throw ArgumentError('This device does not know "$kind" yet — update Rieki on the main device.');
    }
  }

  Future<int> _saleId(String no) async {
    final s = await (db.select(db.sales)..where((x) => x.invoiceNo.equals(no))).getSingleOrNull();
    if (s == null) throw ArgumentError('Bill $no is not in the main book');
    return s.id;
  }

  // ---------- rows (items, recipes, people, settings, expenses) ----------

  /// One-row tables whose id is always 1: copied as they are, never mapped.
  static bool _fixedId(String t) => t == 'businesses' || t == 'pro_licence';

  final _fks = <String, Map<String, String>>{};

  /// Column → referenced table, from the schema itself.
  Future<Map<String, String>> _fkCols(String t) async {
    final cached = _fks[t];
    if (cached != null) return cached;
    final out = <String, String>{
      for (final r in await db.customSelect('PRAGMA foreign_key_list($t)').get())
        r.read<String>('from'): r.read<String>('table'),
    };
    if (t == 'item_aliases') out['supplier_id'] = 'suppliers'; // no declared FK
    return _fks[t] = out;
  }

  static Variable _var(Object? x) => switch (x) {
    null => const Variable<Object>(null),
    int v => Variable.withInt(v),
    double v => Variable.withReal(v),
    bool v => Variable.withBool(v),
    _ => Variable.withString('$x'),
  };

  Future<void> _applyRow(Map<String, Object?> d, Map<String, Map<int, int>> ids) async {
    final t = d['t'] as String;
    if (!AppDatabase.syncedTables.contains(t)) throw ArgumentError('Unexpected table $t');
    final table = db.allTables.firstWhere((x) => x.actualTableName == t);
    final op = d['op'] as String;
    final id = d['id'] as int;
    if (op == 'delete') {
      await db.customUpdate(
        'DELETE FROM $t WHERE id = ?',
        variables: [Variable.withInt(_m(ids, t, id)!)],
        updates: {table},
        updateKind: UpdateKind.delete,
      );
      return;
    }
    final v = Map<String, Object?>.of(d['v'] as Map<String, Object?>);
    for (final e in (await _fkCols(t)).entries) {
      if (v[e.key] != null) v[e.key] = _m(ids, e.value, v[e.key]);
    }
    // The row's permanent id already here: that row, whatever its number.
    if (v['uid'] is String && _uidTables.contains(t)) {
      final here = await db.customSelect('SELECT id FROM $t WHERE uid = ?', variables: [Variable.withString(v['uid'] as String)]).getSingleOrNull();
      if (here != null) _put(ids, t, id, here.read<int>('id'));
    }
    final mapped = _m(ids, t, id)!;
    final exists = (await db.customSelect('SELECT 1 FROM $t WHERE id = ?', variables: [Variable.withInt(mapped)]).get()).isNotEmpty;
    // Already made here by an earlier entry (resent after a lost reply, or
    // merged with a later edit): an update, never a second copy.
    final known = ids[t]?.containsKey(id) ?? false;
    if (op == 'insert' && !known && !(_fixedId(t) && exists)) {
      final cols = v.keys.where((c) => c != 'id' || _fixedId(t)).toList();
      final newId = await db.customInsert(
        'INSERT INTO $t (${cols.join(', ')}) VALUES (${List.filled(cols.length, '?').join(', ')})',
        variables: [for (final c in cols) _var(v[c])],
        updates: {table},
      );
      if (!_fixedId(t)) _put(ids, t, id, newId);
      return;
    }
    if (!exists) throw ArgumentError('A changed record ($t $id) is not in the main book');
    final cols = v.keys.where((c) => c != 'id').toList();
    await db.customUpdate(
      'UPDATE $t SET ${cols.map((c) => '$c = ?').join(', ')} WHERE id = ?',
      variables: [for (final c in cols) _var(v[c]), Variable.withInt(mapped)],
      updates: {table},
      updateKind: UpdateKind.update,
    );
  }

  // ---------- handing the book to a helper ----------

  /// Prepares a copy of the main book for a helper: the helper keeps its own
  /// identity (id, role, series letter) and starts with an empty outbox.
  /// [forHelper]: a fresh copy of the main book, so the outbox and sync log
  /// start empty; a restore ([forHelper] false) keeps them.
  /// Helper: take in the main device's [book] inside the open database, so
  /// open screens stay where they are and simply refresh. (Swapping the file
  /// rebuilt the whole app and dropped the person on Home at every sync.)
  /// This device's identity is kept, with [mainAddress] saved; its outbox
  /// and sync log are cleared (the main now holds those records). False when
  /// the book comes from another app version: the caller then swaps the
  /// file, which upgrades it.
  ///
  /// [sentUpTo]: the last outbox entry the main has taken in. Anything saved
  /// here after it (a bill, an item edit while the sync ran) is checked for
  /// inside the same transaction: then nothing changes and [SyncChanged] is
  /// thrown — the entry stays and goes with the next sync (2026-11-26).
  Future<bool> takeInPlace(File book, String mainAddress, {int? sentUpTo}) async {
    // This device's own: identity, entries not yet sent, and bills parked
    // at this counter (never synced).
    const own = {'this_device', 'outbox', 'sync_log', 'held_bills'};
    Future<int> version(String schema) async =>
        (await db.customSelect('PRAGMA $schema.user_version').getSingle()).data.values.first as int;
    Future<List<String>> columns(String schema, String t) async =>
        (await db.customSelect('PRAGMA $schema.table_info("$t")').get()).map((r) => r.read<String>('name')).toList();

    await db.customStatement('ATTACH DATABASE ? AS book', [book.path]);
    try {
      if (await version('book') != await version('main')) return false;
      final tables = (await db
              .customSelect("SELECT name FROM book.sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'")
              .get())
          .map((r) => r.read<String>('name'))
          .where((t) => !own.contains(t))
          .toList();
      final copy = <String, String>{};
      for (final t in tables) {
        final mine = await columns('main', t);
        if (mine.isEmpty) return false;
        // By name: a table grown by upgrades has its columns in another order.
        final theirs = (await columns('book', t)).toSet();
        copy[t] = mine.where(theirs.contains).map((c) => '"$c"').join(', ');
      }
      await db.transaction(() async {
        if (sentUpTo != null) {
          final newer = await (db.select(db.outbox)..where((o) => o.id.isBiggerThanValue(sentUpTo))).get();
          if (newer.isNotEmpty) throw SyncChanged();
        }
        await db.customStatement('PRAGMA defer_foreign_keys = ON');
        await db.syncTriggers(helper: false); // the main's rows are not changes of ours
        for (final t in tables) {
          await db.customStatement('DELETE FROM main."$t"');
        }
        for (final MapEntry(key: t, value: cols) in copy.entries) {
          await db.customStatement('INSERT INTO main."$t" ($cols) SELECT $cols FROM book."$t"');
        }
        await db.delete(db.outbox).go();
        await db.delete(db.syncLog).go();
        await (db.update(db.thisDevice)..where((d) => d.id.equals(1)))
            .write(ThisDeviceCompanion(mainAddress: Value(mainAddress)));
        await db.syncTriggers(helper: true);
      });
      db.markTablesUpdated(db.allTables);
      return true;
    } finally {
      await db.customStatement('DETACH DATABASE book');
    }
  }

  static Future<void> stampDevice(File book, DeviceRow me, {bool forHelper = true}) async {
    final copy = AppDatabase(NativeDatabase(book));
    try {
      await copy.ensureDevice();
      await copy.update(copy.thisDevice).write(
        ThisDeviceCompanion(
          deviceId: Value(me.deviceId),
          name: Value(me.name),
          role: Value(me.role),
          seriesCode: Value(me.seriesCode),
          pairingId: Value(me.pairingId),
          mainAddress: Value(me.mainAddress),
        ),
      );
      await copy.syncTriggers(helper: me.role == DeviceRole.helper);
      if (forHelper) {
        await copy.delete(copy.outbox).go();
        await copy.delete(copy.syncLog).go();
      }
    } finally {
      await copy.close();
    }
  }
}

/// Something was saved here while a sync ran: the main book is not taken in
/// this time (nothing lost); the next sync, a moment later, sends it.
class SyncChanged implements Exception {
  @override
  String toString() => 'Something changed while syncing — syncing again in a moment.';
}

/// Saving while a sync runs (see [SyncService.paused]).
class SyncBusy implements Exception {
  @override
  String toString() => 'Syncing with your other devices — wait a moment, then save again.';
}

class ReplayResult {
  int applied = 0;
  int skipped = 0;
  final List<String> problems = [];

  /// Outbox uids taken in now or before (docs/08 C): the helper may forget them.
  final List<String> taken = [];
}

// ---------- JSON codecs (exact: Rationals travel as "num/den") ----------

String? rs(Rational? v) => v == null ? null : '${v.numerator}/${v.denominator}';

Rational? r(Object? s) {
  if (s == null) return null;
  final p = (s as String).split('/');
  return Rational(BigInt.parse(p[0]), BigInt.parse(p[1]));
}

String? _d(DateTime? t) => t?.toIso8601String();
DateTime? _t(Object? s) => s == null ? null : DateTime.parse(s as String);

Map<String, Object?> saleDraftToJson(SaleDraft d) => {
  'customerId': d.customerId,
  'date': d.date.toIso8601String(),
  'channelId': d.channelId,
  'incl': d.pricesIncludeTax,
  'notes': d.notes,
  // Bill discount (docs R9a). Missing before 1.3: a helper's bill reached the
  // main without it (2026-11-26). Older devices send none: read as zero.
  'billDisc': rs(d.discount),
  'billDiscPct': d.discountPercent,
  'lines': [
    for (final l in d.lines)
      {'item': l.itemId, 'qty': rs(l.qty), 'unit': l.unit, 'price': rs(l.price), 'disc': rs(l.discount), 'gst': rs(l.gstRate)},
  ],
  'paid': {for (final e in d.paid.entries) e.key.name: rs(e.value)},
};

SaleDraft saleDraftFromJson(Map<String, Object?> j) {
  final d = SaleDraft()
    ..customerId = j['customerId'] as int?
    ..date = DateTime.parse(j['date'] as String)
    ..channelId = j['channelId'] as int?
    ..pricesIncludeTax = j['incl'] as bool
    ..notes = j['notes'] as String? ?? ''
    ..discount = r(j['billDisc']) ?? zero
    ..discountPercent = j['billDiscPct'] as bool? ?? false;
  for (final l in (j['lines'] as List).cast<Map<String, Object?>>()) {
    d.lines.add(
      SaleLineDraft()
        ..itemId = l['item'] as int
        ..qty = r(l['qty'])!
        ..unit = l['unit'] as String
        ..price = r(l['price'])
        ..discount = r(l['disc']) ?? zero
        ..gstRate = r(l['gst']) ?? zero,
    );
  }
  for (final e in (j['paid'] as Map<String, Object?>).entries) {
    d.paid[PayMode.values.byName(e.key)] = r(e.value)!;
  }
  return d;
}

Map<String, Object?> purchaseDraftToJson(PurchaseDraft d) => {
  'supplierId': d.supplierId,
  'billNo': d.billNo,
  'date': d.date.toIso8601String(),
  'billDiscount': rs(d.billDiscount),
  'notes': d.notes,
  'gstBill': d.gstBill,
  'charges': [for (final (n, a) in d.charges) [n, rs(a)]],
  'eInvoice': d.eInvoice == null ? null : {'irn': d.eInvoice!.irn, 'total': rs(d.eInvoice!.totalValue)},
  'paid': d.paid == null ? null : {for (final e in d.paid!.entries) e.key.name: rs(e.value)},
  'lines': [
    for (final l in d.lines)
      {
        'itemId': l.itemId,
        'qty': rs(l.qty),
        'unit': l.unit,
        'rate': rs(l.rate),
        'incl': l.rateIncludesTax,
        'disc': rs(l.discount),
        'gst': rs(l.gstRate),
        'itc': l.itcEligible,
        'batchNo': l.batchNo,
        'expiry': _d(l.expiry),
        'mfg': _d(l.mfgDate),
        'billText': l.billText,
        'billUnit': l.billUnit,
        'billHsn': l.billHsn,
        'gstFromBill': l.gstFromBill,
        'billQty': rs(l.billQty),
        'billRate': rs(l.billRate),
        'billAmount': rs(l.billAmount),
      },
  ],
};

PurchaseDraft purchaseDraftFromJson(Map<String, Object?> j) {
  final d = PurchaseDraft()
    ..supplierId = j['supplierId'] as int?
    ..billNo = j['billNo'] as String? ?? ''
    ..date = DateTime.parse(j['date'] as String)
    ..billDiscount = r(j['billDiscount']) ?? zero
    ..notes = j['notes'] as String? ?? ''
    ..gstBill = j['gstBill'] as bool? ?? true;
  for (final c in (j['charges'] as List).cast<List>()) {
    d.charges.add((c[0] as String, r(c[1])!));
  }
  final e = j['eInvoice'] as Map<String, Object?>?;
  if (e != null) {
    d.eInvoice = EInvoiceQr(
      sellerGstin: '',
      buyerGstin: '',
      docNo: d.billNo,
      docType: 'INV',
      docDate: null,
      totalValue: r(e['total']),
      itemCount: null,
      mainHsn: '',
      irn: e['irn'] as String? ?? '',
    );
  }
  final paid = j['paid'] as Map<String, Object?>?;
  if (paid != null) d.paid = {for (final p in paid.entries) PayMode.values.byName(p.key): r(p.value)!};
  d.lines.clear();
  for (final l in (j['lines'] as List).cast<Map<String, Object?>>()) {
    d.lines.add(
      PurchaseLineDraft()
        ..itemId = l['itemId'] as int?
        ..qty = r(l['qty'])!
        ..unit = l['unit'] as String
        ..rate = r(l['rate'])
        ..rateIncludesTax = l['incl'] as bool? ?? false
        ..discount = r(l['disc']) ?? zero
        ..gstRate = r(l['gst']) ?? zero
        ..itcEligible = l['itc'] as bool? ?? true
        ..batchNo = l['batchNo'] as String? ?? ''
        ..expiry = _t(l['expiry'])
        ..mfgDate = _t(l['mfg'])
        ..billText = l['billText'] as String? ?? ''
        ..billUnit = l['billUnit'] as String? ?? ''
        ..billHsn = l['billHsn'] as String? ?? ''
        ..gstFromBill = l['gstFromBill'] as bool? ?? false
        ..billQty = r(l['billQty'])
        ..billRate = r(l['billRate'])
        ..billAmount = r(l['billAmount']),
    );
  }
  return d;
}

Map<String, Object?> runDraftToJson(RunDraft d) => {
  'formulaId': d.formulaId,
  'batches': rs(d.batches),
  'actual': {for (final e in d.actual.entries) '${e.key}': rs(e.value)},
  'outputQty': rs(d.outputQty),
  'date': d.date.toIso8601String(),
  'expiry': _d(d.expiry),
  'expiryEdited': d.expiryEdited,
  'batchNo': d.batchNo,
  'makeSub': d.makeSubRecipes,
  'notes': d.notes,
};

RunDraft runDraftFromJson(Map<String, Object?> j) {
  final d = RunDraft(j['formulaId'] as int)
    ..batches = r(j['batches'])!
    ..outputQty = r(j['outputQty'])
    ..date = DateTime.parse(j['date'] as String)
    ..expiry = _t(j['expiry'])
    ..expiryEdited = j['expiryEdited'] as bool? ?? false
    ..batchNo = j['batchNo'] as String? ?? ''
    ..makeSubRecipes = j['makeSub'] as bool? ?? true
    ..notes = j['notes'] as String? ?? '';
  for (final e in (j['actual'] as Map<String, Object?>).entries) {
    d.actual[int.parse(e.key)] = r(e.value)!;
  }
  return d;
}

Map<String, Object?> returnDraftToJson(ReturnDraft d) => {
  'saleId': d.saleId,
  'date': d.date.toIso8601String(),
  'refundMode': d.refundMode?.name,
  'reason': d.reason,
  'lines': {for (final e in d.lines.entries) '${e.key}': {'qty': rs(e.value.qty), 'restock': e.value.restock}},
};

ReturnDraft returnDraftFromJson(Map<String, Object?> j) {
  final d = ReturnDraft(j['saleId'] as int)
    ..date = DateTime.parse(j['date'] as String)
    ..refundMode = j['refundMode'] == null ? null : PayMode.values.byName(j['refundMode'] as String)
    ..reason = j['reason'] as String? ?? '';
  for (final e in (j['lines'] as Map<String, Object?>).entries) {
    final l = e.value as Map<String, Object?>;
    final id = int.parse(e.key);
    d.lines[id] = ReturnLineDraft(id)
      ..qty = r(l['qty'])!
      ..restock = l['restock'] as bool? ?? true;
  }
  return d;
}

Map<String, Object?> purchaseReturnDraftToJson(PurchaseReturnDraft d) => {
  'billId': d.billId,
  'date': d.date.toIso8601String(),
  'settlement': d.settlement,
  'reason': d.reason,
  'lines': {for (final e in d.lines.entries) '${e.key}': rs(e.value.qty)},
};

PurchaseReturnDraft purchaseReturnDraftFromJson(Map<String, Object?> j) {
  final d = PurchaseReturnDraft(j['billId'] as int)
    ..date = DateTime.parse(j['date'] as String)
    ..settlement = j['settlement'] as String? ?? 'refund'
    ..reason = j['reason'] as String? ?? '';
  for (final e in (j['lines'] as Map<String, Object?>).entries) {
    final id = int.parse(e.key);
    d.lines[id] = PurchaseReturnLineDraft(id)..qty = r(e.value)!;
  }
  return d;
}

Map<String, Object?> openingLineToJson(OpeningLine l) => {
  'itemId': l.itemId,
  'qty': rs(l.qty),
  'unitCost': rs(l.unitCost),
  'expiry': _d(l.expiry),
  'batchNo': l.batchNo,
};

OpeningLine openingLineFromJson(Map<String, Object?> j) => OpeningLine(j['itemId'] as int)
  ..qty = r(j['qty'])!
  ..unitCost = r(j['unitCost'])
  ..expiry = _t(j['expiry'])
  ..batchNo = j['batchNo'] as String? ?? '';
