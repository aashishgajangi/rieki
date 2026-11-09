import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'sales_service.dart';
import 'store.dart';

/// Wi-Fi sync, step 2 (docs/07-sync-design.md): what a helper records goes
/// into its outbox as the original draft; the main device replays it through
/// the normal services, so every check and every costing rule applies once,
/// on the book of record.
///
/// Kinds so far: customer, sale, sale_edit, sale_cancel, payment.
class SyncService {
  final AppDatabase db;
  final RiekiStore store;
  SyncService(this.db, this.store);

  bool get isHelper => store.device?.role == DeviceRole.helper;

  /// On a helper: keep [data] for the main device. Call inside the same
  /// transaction as the posting, so the two can never disagree.
  Future<void> record(String kind, Map<String, Object?> data, {String docNo = ''}) async {
    if (!isHelper) return;
    await db.into(db.outbox).insert(OutboxCompanion.insert(kind: kind, payload: jsonEncode(data), docNo: Value(docNo)));
  }

  Future<List<OutboxRow>> pending() => (db.select(db.outbox)..orderBy([(o) => OrderingTerm.asc(o.id)])).get();

  // ---------- replay on the main device ----------

  /// Applies a helper's outbox in order. Each entry is applied once (keyed by
  /// device id + outbox id), so sending the same outbox twice changes nothing.
  /// Entries that cannot be applied are kept in the sync log with the reason
  /// and can be retried after the owner fixes the cause (e.g. adds stock).
  Future<ReplayResult> replay(String fromDevice, List<OutboxRow> rows) async {
    if (isHelper) throw StateError('Only the main device takes in other devices\' records.');
    final result = ReplayResult();
    final customers = <int, int>{}; // helper's new customer id → main's id
    for (final row in rows) {
      final key = '$fromDevice:${row.id}';
      if (await _done(key)) {
        result.skipped++;
        continue;
      }
      final data = _remap(row.kind, jsonDecode(row.payload) as Map<String, Object?>, customers);
      try {
        await db.transaction(() async {
          await _apply(row.kind, data, customers);
          await _log(key, row, data, null);
        });
        result.applied++;
      } catch (e) {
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
    final rows = await (db.select(db.syncLog)..where((l) => l.error.isNotNull())).get();
    for (final r in rows) {
      final data = jsonDecode(r.payload) as Map<String, Object?>;
      try {
        await db.transaction(() async {
          await _apply(r.kind, data, {});
          await (db.update(db.syncLog)..where((l) => l.key.equals(r.key))).write(
            SyncLogCompanion(error: const Value(null), at: Value(DateTime.now())),
          );
        });
        result.applied++;
      } catch (e) {
        await (db.update(db.syncLog)..where((l) => l.key.equals(r.key))).write(SyncLogCompanion(error: Value(_message(e))));
        result.problems.add('${r.kind} ${r.docNo}: ${_message(e)}');
      }
    }
    return result;
  }

  Future<List<SyncLogRow>> problems() => (db.select(db.syncLog)..where((l) => l.error.isNotNull())).get();

  Future<bool> _done(String key) async =>
      (await (db.select(db.syncLog)..where((l) => l.key.equals(key) & l.error.isNull())).getSingleOrNull()) != null;

  Future<void> _log(String key, OutboxRow row, Map<String, Object?> data, String? error) => db
      .into(db.syncLog)
      .insertOnConflictUpdate(
        SyncLogCompanion.insert(
          key: key,
          kind: row.kind,
          docNo: Value(row.docNo),
          payload: jsonEncode(data),
          error: Value(error),
        ),
      );

  static String _label(OutboxRow r) => r.docNo.isEmpty ? r.kind : '${r.kind} ${r.docNo}';

  static String _message(Object e) => switch (e) {
    InsufficientStock(:final itemId, :final available) => 'not enough stock of item $itemId (have ${qtyText(available)})',
    ArgumentError(:final message) => '$message',
    StateError(:final message) => message,
    _ => '$e',
  };

  Map<String, Object?> _remap(String kind, Map<String, Object?> d, Map<int, int> customers) {
    int? map(Object? id) => id == null ? null : (customers[id as int] ?? id);
    switch (kind) {
      case 'customer':
        if (d['isNew'] != true) d['id'] = map(d['id']);
      case 'sale' || 'sale_edit':
        final draft = d['draft'] as Map<String, Object?>;
        draft['customerId'] = map(draft['customerId']);
      case 'payment':
        d['customerId'] = map(d['customerId']);
    }
    return d;
  }

  Future<void> _apply(String kind, Map<String, Object?> d, Map<int, int> customers) async {
    final sales = store.salesSvc;
    switch (kind) {
      case 'customer':
        final comp = customerFromJson(d);
        if (d['isNew'] == true) {
          final id = await db.into(db.customers).insert(comp);
          customers[d['id'] as int] = id;
          await _waitFor(() => store.salesSvc.customer(id) != null);
        } else {
          await (db.update(db.customers)..where((c) => c.id.equals(d['id'] as int))).write(comp);
        }
      case 'sale':
        final no = d['no'] as String;
        final exists = await (db.select(db.sales)..where((s) => s.invoiceNo.equals(no))).getSingleOrNull();
        if (exists != null) return; // already in the book
        await sales.post(saleDraftFromJson(d['draft'] as Map<String, Object?>), number: no);
      case 'sale_edit':
        final id = await _saleId(d['no'] as String);
        await sales.edit(id, saleDraftFromJson(d['draft'] as Map<String, Object?>), reason: d['reason'] as String? ?? '');
      case 'sale_cancel':
        final id = await _saleId(d['no'] as String);
        final s = await (db.select(db.sales)..where((x) => x.id.equals(id))).getSingle();
        if (s.cancelled) return;
        await sales.cancel(id, reason: d['reason'] as String? ?? '');
      case 'payment':
        await sales.receivePayment(
          d['customerId'] as int,
          r(d['amount'])!,
          PayMode.values.byName(d['mode'] as String),
          note: d['note'] as String? ?? '',
          date: DateTime.parse(d['date'] as String),
        );
      default:
        throw ArgumentError('This device does not know "$kind" yet — update Rieki on the main device.');
    }
  }

  Future<int> _saleId(String no) async {
    final s = await (db.select(db.sales)..where((x) => x.invoiceNo.equals(no))).getSingleOrNull();
    if (s == null) throw ArgumentError('Bill $no is not in the main book');
    return s.id;
  }

  /// The live store refreshes from the database a moment after a write.
  Future<void> _waitFor(bool Function() ready) async {
    for (var i = 0; i < 100 && !ready(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  // ---------- handing the book to a helper ----------

  /// Prepares a copy of the main book for a helper: the helper keeps its own
  /// identity (id, role, series letter) and starts with an empty outbox.
  /// Also used when restoring a backup, so a device never takes on another
  /// device's identity.
  /// [forHelper]: a fresh copy of the main book, so the outbox and sync log
  /// start empty; a restore ([forHelper] false) keeps them.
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
        ),
      );
      if (forHelper) {
        await copy.delete(copy.outbox).go();
        await copy.delete(copy.syncLog).go();
      }
    } finally {
      await copy.close();
    }
  }
}

class ReplayResult {
  int applied = 0;
  int skipped = 0;
  final List<String> problems = [];
}

// ---------- JSON codecs (exact: Rationals travel as "num/den") ----------

String? rs(Rational? v) => v == null ? null : '${v.numerator}/${v.denominator}';

Rational? r(Object? s) {
  if (s == null) return null;
  final p = (s as String).split('/');
  return Rational(BigInt.parse(p[0]), BigInt.parse(p[1]));
}

Map<String, Object?> saleDraftToJson(SaleDraft d) => {
  'customerId': d.customerId,
  'date': d.date.toIso8601String(),
  'channelId': d.channelId,
  'incl': d.pricesIncludeTax,
  'notes': d.notes,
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
    ..notes = j['notes'] as String? ?? '';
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

Map<String, Object?> customerToJson(CustomersCompanion c) => {
  'name': c.name.value,
  'phone': c.phone.present ? c.phone.value : '',
  'gstin': c.gstin.present ? c.gstin.value : null,
  'stateCode': c.stateCode.present ? c.stateCode.value : null,
  'address': c.address.present ? c.address.value : '',
  'type': c.type.value.name,
  'openingDue': rs(c.openingDue.present ? c.openingDue.value : zero),
};

CustomersCompanion customerFromJson(Map<String, Object?> j) => CustomersCompanion(
  name: Value(j['name'] as String),
  phone: Value(j['phone'] as String? ?? ''),
  gstin: Value(j['gstin'] as String?),
  stateCode: Value(j['stateCode'] as String?),
  address: Value(j['address'] as String? ?? ''),
  type: Value(CustomerType.values.byName(j['type'] as String)),
  openingDue: Value(r(j['openingDue']) ?? zero),
);
