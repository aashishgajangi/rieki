import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'store.dart';
import 'sync_service.dart';

/// All stock changes go through here. Each operation:
///   1. rebuilds the ledger from the database (the source of truth),
///   2. lets the engine decide lots and costs (docs R2, R3),
///   3. writes the new append-only rows in one transaction.

class PurchaseLineDraft {
  int? itemId;

  /// How a line read from a bill found its item (null: picked by the owner
  /// or typed by hand). Name matches are shown for checking.
  MatchedBy? matchedBy;
  Rational qty = one;
  String unit = '';
  Rational? rate;
  bool rateIncludesTax = false;
  Rational discount = zero;
  Rational gstRate = zero;
  bool itcEligible = true;
  String batchNo = '';
  DateTime? expiry;
  DateTime? mfgDate;

  /// Read from a PDF/photo bill (docs R21): the item text and unit as
  /// printed, and whether the GST rate came from the bill.
  String billText = '';
  String billUnit = '';
  String billHsn = '';
  bool gstFromBill = false;

  /// The bill's own figures for this line (qty, rate, amount before GST), to
  /// compare with what the owner enters.
  Rational? billQty, billRate, billAmount;

  /// Value of the line as entered, before GST (what the bill calls amount).
  Rational? get enteredValue {
    final r = rate;
    if (r == null) return null;
    var gross = qty * r;
    if (rateIncludesTax) gross = gross / (one + pct(gstRate));
    return gross - discount;
  }
}

class PurchaseDraft {
  int? supplierId;
  String billNo = '';
  DateTime date = DateTime.now();
  final List<PurchaseLineDraft> lines = [PurchaseLineDraft()];
  final List<(String, Rational)> charges = [];
  Rational billDiscount = zero;
  String notes = '';

  /// Set when the bill's e-invoice QR was scanned.
  EInvoiceQr? eInvoice;

  /// The bill this draft was read from (PDF or photo), with its checks.
  ReadBill? readBill;

  /// False: bought without a GST bill — every line has no GST and no credit,
  /// and what was paid is the cost.
  bool gstBill = true;

  /// Paid at purchase time by mode. Null = paid in full by cash (default).
  /// Empty map = everything on credit (needs a supplier).
  Map<PayMode, Rational>? paid;
}

final _rand = Random();
int _lotCounter = 0;

/// Unique, sortable lot id (works offline on many devices).
String newLotId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${(_lotCounter++).toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

StockMovement toMovement(MovementRow r) => StockMovement(
  seq: r.id,
  itemId: '${r.itemId}',
  lotId: r.lotId,
  type: r.type,
  qty: r.qty,
  value: r.value,
  at: r.at,
  ref: r.ref,
  estimated: r.estimated,
  reverses: r.reverses,
);

LotInfo toLotInfo(LotRow r) => LotInfo(id: r.id, itemId: '${r.itemId}', receivedAt: r.receivedAt, expiry: r.expiry);

class StockService {
  final AppDatabase db;
  final RiekiStore store;
  StockService(this.db, this.store);

  Future<Inventory> _loadInventory() async {
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    return Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
  }

  Future<void> _writeMovements(Iterable<StockMovement> ms, {String note = '', int? postedAt}) async {
    for (final m in ms) {
      await db
          .into(db.stockMovements)
          .insert(
            StockMovementsCompanion.insert(
              id: Value(m.seq),
              itemId: int.parse(m.itemId),
              lotId: Value(m.lotId),
              type: m.type,
              qty: m.qty,
              value: m.value,
              at: m.at,
              postedAt: Value(postedAt ?? store.sync.postedAt()),
              ref: Value(m.ref),
              note: Value(note),
              estimated: Value(m.estimated),
              reverses: Value(m.reverses),
            ),
          );
    }
  }

  /// Already-posted bill with the same supplier + bill no., or same IRN.
  PurchaseBillRow? findDuplicate(PurchaseDraft d) {
    final no = d.billNo.trim().toLowerCase();
    final irn = d.eInvoice?.irn ?? '';
    for (final b in store.purchaseBills) {
      if (b.reversed) continue;
      if (irn.isNotEmpty && b.irn == irn) return b;
      if (no.isNotEmpty && b.billNo.trim().toLowerCase() == no && b.supplierId == d.supplierId) return b;
    }
    return null;
  }

  /// Lines of the latest (not reversed) bill from [supplierId], as a new draft's lines.
  List<PurchaseLineDraft> repeatLastBill(int supplierId, DateTime billDate) {
    final last = store.purchaseBills.where((b) => b.supplierId == supplierId && !b.reversed).firstOrNull;
    if (last == null) return [];
    return [
      for (final l in store.purchaseLines.where((l) => l.billId == last.id))
        PurchaseLineDraft()
          ..itemId = l.itemId
          ..qty = l.qty
          ..unit = l.unit
          ..rate = l.rate
          ..rateIncludesTax = l.rateIncludesTax
          ..gstRate = l.gstRate
          ..itcEligible = l.itcEligible
          ..expiry = () {
            final it = store.item(l.itemId);
            return it != null && it.expiryTracked && it.shelfLifeDays != null
                ? billDate.add(Duration(days: it.shelfLifeDays!))
                : null;
          }(),
    ];
  }

  /// Supplier in another state → IGST, else CGST+SGST.
  bool isInterStateSupplier(int? supplierId) {
    final home = store.business?.stateCode;
    final s = store.suppliers.where((x) => x.id == supplierId).firstOrNull;
    if (home == null || s?.stateCode == null) return false;
    return isInterState(home, s!.stateCode!);
  }

  /// Landed-cost preview for a draft (no writes). Null if incomplete.
  LandedCostResult? preview(PurchaseDraft d) {
    final lines = d.lines.where((l) => l.itemId != null && l.rate != null && l.qty > zero && l.unit.isNotEmpty);
    if (lines.isEmpty) return null;
    return computeLandedCost(
      PurchaseBill(
        scheme: store.business?.gstScheme ?? GstScheme.regular,
        lines: [
          for (final l in lines)
            PurchaseLine(
              itemId: '${l.itemId}',
              qty: l.qty,
              unit: Units.parse(l.unit),
              rate: l.rate!,
              rateIncludesTax: l.rateIncludesTax,
              lineDiscount: l.discount,
              gstRate: l.gstRate,
              itcEligible: l.itcEligible,
              converter: store.converter(l.itemId!),
            ),
        ],
        charges: [for (final (n, a) in d.charges) PurchaseCharge(n, a)],
        billDiscount: d.billDiscount,
      ),
    );
  }

  /// Posts a purchase bill: creates one lot per line at landed cost.
  Future<int> postPurchase(PurchaseDraft d) => db.transaction(() async {
    final id = await _post(d);
    await store.sync.record(
      'purchase',
      {'billId': id, 'draft': purchaseDraftToJson(d)},
      docNo: d.billNo,
      lines: ('purchase_bill_lines', 'bill_id', id),
    );
    return id;
  });

  /// Edits a saved bill in place (docs R19): same bill id. Its stock receipts
  /// are reversed (only if none of that stock has been used yet) and the new
  /// lines are received into new batches; the bill's own payments are
  /// replaced by [d.paid]; the old bill goes to the edit history.
  Future<void> editPurchase(int billId, PurchaseDraft d, {String reason = ''}) => db.transaction(() async {
    await _post(d, replaceId: billId, reason: reason);
    await store.sync.record(
      'purchase_edit',
      {'billId': billId, 'draft': purchaseDraftToJson(d), 'reason': reason},
      docNo: d.billNo,
      lines: ('purchase_bill_lines', 'bill_id', billId),
    );
  });

  /// Receipts of a bill still in effect (not reversed by a reversal or edit).
  static List<StockMovement> activeReceipts(Inventory inv, int billId) {
    final reversed = {for (final m in inv.movements) ?m.reverses};
    return inv.movements
        .where((m) => m.ref == 'PB$billId' && m.type == MovementType.purchase && !reversed.contains(m.seq))
        .toList();
  }

  /// Why a bill cannot be edited right now, or null if it can.
  String? editBlocker(int billId) {
    final b = store.purchaseBills.where((x) => x.id == billId).firstOrNull;
    if (b == null) return 'Bill not found';
    if (b.reversed) return 'This bill is reversed, so it cannot be edited.';
    if (store.debitNotes.any((n) => n.billId == billId)) {
      return 'Items from this bill were returned to the supplier, so it cannot be edited.';
    }
    final inv = store.inventory;
    for (final m in activeReceipts(inv, billId)) {
      final lot = inv.lotsOf(m.itemId).where((l) => l.id == m.lotId).firstOrNull;
      if (lot == null || lot.remainingQty != m.qty) {
        return 'Some stock from this bill (${store.nameOf(m.itemId)}) is already used, so the bill cannot be '
            'edited. Return items to the supplier or record a stock count instead.';
      }
    }
    return null;
  }

  /// A draft filled from a saved bill, for the edit screen.
  Future<PurchaseDraft> draftFrom(int billId) async {
    final b = store.purchaseBills.firstWhere((x) => x.id == billId);
    final d = PurchaseDraft()
      ..supplierId = b.supplierId
      ..billNo = b.billNo
      ..date = b.billDate
      ..billDiscount = b.billDiscount
      ..notes = b.notes
      ..gstBill = b.gstBill;
    d.lines.clear();
    final lines = store.purchaseLines.where((l) => l.billId == billId).toList()..sort((a, b) => a.id.compareTo(b.id));
    for (final l in lines) {
      final lot = store.lot(l.lotId);
      d.lines.add(
        PurchaseLineDraft()
          ..itemId = l.itemId
          ..qty = l.qty
          ..unit = l.unit
          ..rate = l.rate
          ..rateIncludesTax = l.rateIncludesTax
          ..discount = l.lineDiscount
          ..gstRate = l.gstRate
          ..itcEligible = l.itcEligible
          ..batchNo = lot?.batchNo ?? ''
          ..expiry = lot?.expiry
          ..mfgDate = lot?.mfgDate,
      );
    }
    final charges = await (db.select(db.purchaseCharges)..where((c) => c.billId.equals(billId))).get();
    d.charges.addAll([for (final c in charges) (c.name, c.amount)]);
    final pays = store.supplierPayments.where((p) => p.billId == billId && !p.cancelled);
    d.paid = {};
    for (final p in pays) {
      d.paid![p.mode] = (d.paid![p.mode] ?? zero) + p.amount;
    }
    return d;
  }

  Future<int> _post(PurchaseDraft d, {int? replaceId, String reason = ''}) async {
    if (!d.gstBill) noGstBill(d);
    final complete = d.lines.where((l) => l.itemId != null).toList();
    if (complete.isEmpty) throw ArgumentError('Add at least one item');
    for (final l in complete) {
      final it = store.item(l.itemId!);
      if (it != null && !it.trackStock) {
        throw ArgumentError('${it.name} is not kept in stock. Switch on "Track stock" for it (Items), then enter the purchase.');
      }
    }
    for (final l in complete) {
      if (l.rate == null) throw ArgumentError('Enter a rate for ${store.item(l.itemId!)?.name}');
    }
    final result = preview(d)!;
    final paidModes = d.paid == null
        ? {PayMode.cash: result.payable}
        : {
            for (final e in d.paid!.entries)
              if (e.value > zero) e.key: e.value,
          };
    final paidTotal = sumOf(paidModes.values);
    if (paidTotal > result.payable) {
      throw ArgumentError('Paid ${inr(paidTotal)} is more than the bill ${inr(result.payable)}');
    }
    if (paidTotal < result.payable && d.supplierId == null) {
      throw ArgumentError('Unpaid ${inr(result.payable - paidTotal)}: choose the supplier to keep it on credit.');
    }
    final inv = await _loadInventory();
    final PurchaseBillRow? old = replaceId == null
        ? null
        : await (db.select(db.purchaseBills)..where((b) => b.id.equals(replaceId))).getSingle();
    if (old != null) {
      if (old.reversed) throw ArgumentError('This bill is reversed, so it cannot be edited.');
      if ((await (db.select(db.debitNotes)..where((n) => n.billId.equals(old.id))).get()).isNotEmpty) {
        throw ArgumentError('Items from this bill were returned to the supplier, so it cannot be edited.');
      }
      final reversals = <StockMovement>[];
      for (final m in activeReceipts(inv, old.id)) {
        try {
          reversals.add(inv.reverse(m.seq, at: old.billDate, ref: 'PB${old.id}-E'));
        } on ArgumentError {
          throw ArgumentError(
            'Some stock from this bill (${store.nameOf(m.itemId)}) is already used, so the bill cannot be edited. '
            'Return items to the supplier or record a stock count instead.',
          );
        }
      }
      final oldLines = await (db.select(db.purchaseBillLines)..where((l) => l.billId.equals(old.id))).get();
      final oldCharges = await (db.select(db.purchaseCharges)..where((c) => c.billId.equals(old.id))).get();
      final oldPays = await (db.select(
        db.supplierPayments,
      )..where((p) => p.billId.equals(old.id) & p.cancelled.equals(false))).get();
      await db
          .into(db.revisions)
          .insert(
            RevisionsCompanion.insert(
              kind: 'purchase',
              docId: old.id,
              at: DateTime.now(),
              reason: Value(reason.trim()),
              oldTotal: old.payable,
              newTotal: result.payable,
              snapshot: jsonEncode({
                'billNo': old.billNo,
                'date': old.billDate.toIso8601String(),
                'supplier': store.suppliers.where((x) => x.id == old.supplierId).firstOrNull?.name ?? '',
                'taxable': fixed(old.taxable, 2),
                'gst': fixed(old.gst, 2),
                'charges': fixed(old.charges, 2),
                'total': fixed(old.payable, 2),
                'lines': [
                  for (final l in oldLines)
                    {
                      'item': store.item(l.itemId)?.name ?? '${l.itemId}',
                      'qty': qtyText(l.qty),
                      'unit': l.unit,
                      'rate': fixed(l.rate, 2),
                      'gst': qtyText(l.gstRate),
                      'taxable': fixed(l.taxable, 2),
                    },
                ],
                'otherCharges': [
                  for (final c in oldCharges) {'name': c.name, 'amount': fixed(c.amount, 2)},
                ],
                'payments': [
                  for (final p in oldPays) {'mode': p.mode.name, 'amount': fixed(p.amount, 2)},
                ],
              }),
            ),
          );
      await _writeMovements(reversals, note: 'Bill edited');
      await (db.update(db.purchaseBills)..where((b) => b.id.equals(old.id))).write(
        PurchaseBillsCompanion(
          supplierId: Value(d.supplierId),
          billNo: Value(d.billNo.trim()),
          billDate: Value(d.date),
          gstScheme: Value(store.business?.gstScheme ?? GstScheme.regular),
          gstBill: Value(d.gstBill),
          interState: Value(isInterStateSupplier(d.supplierId)),
          billDiscount: Value(d.billDiscount),
          taxable: Value(result.totalTaxable),
          gst: Value(result.totalGst),
          charges: Value(result.totalCharges),
          payable: Value(result.payable),
          notes: Value(d.notes),
          irn: Value(d.eInvoice?.irn ?? old.irn),
          eInvoiceTotal: Value(d.eInvoice?.totalValue ?? old.eInvoiceTotal),
        ),
      );
      await (db.delete(db.purchaseCharges)..where((c) => c.billId.equals(old.id))).go();
      await (db.delete(db.purchaseBillLines)..where((l) => l.billId.equals(old.id))).go();
      await (db.update(
        db.supplierPayments,
      )..where((p) => p.billId.equals(old.id))).write(const SupplierPaymentsCompanion(cancelled: Value(true)));
    }
    final billId =
        old?.id ??
        await db
            .into(db.purchaseBills)
            .insert(
              PurchaseBillsCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),
                supplierId: Value(d.supplierId),
                billNo: Value(d.billNo.trim()),
                billDate: d.date,
                gstScheme: store.business?.gstScheme ?? GstScheme.regular,
                gstBill: Value(d.gstBill),
                interState: Value(isInterStateSupplier(d.supplierId)),
                billDiscount: Value(d.billDiscount),
                taxable: result.totalTaxable,
                gst: result.totalGst,
                charges: result.totalCharges,
                payable: result.payable,
                notes: Value(d.notes),
                irn: Value(d.eInvoice?.irn),
                eInvoiceTotal: Value(d.eInvoice?.totalValue),
              ),
            );
    for (final (n, a) in d.charges) {
      await db.into(db.purchaseCharges).insert(PurchaseChargesCompanion.insert(billId: billId, name: n, amount: a));
    }
    for (var i = 0; i < complete.length; i++) {
      final l = complete[i];
      final ll = result.lines[i];
      final lotId = newLotId();
      await db
          .into(db.lots)
          .insert(
            LotsCompanion.insert(
              id: lotId,
              itemId: l.itemId!,
              receivedAt: d.date,
              expiry: Value(l.expiry),
              batchNo: Value(l.batchNo.trim()),
              mfgDate: Value(l.mfgDate),
            ),
          );
      inv.receive(
        itemId: '${l.itemId}',
        qty: ll.stockQty,
        value: ll.landedValue,
        at: d.date,
        lotId: lotId,
        expiry: l.expiry,
        ref: 'PB$billId',
      );
      await db
          .into(db.purchaseBillLines)
          .insert(
            PurchaseBillLinesCompanion.insert(
              billId: billId,
              itemId: l.itemId!,
              qty: l.qty,
              unit: l.unit,
              rate: l.rate!,
              rateIncludesTax: Value(l.rateIncludesTax),
              lineDiscount: Value(l.discount),
              gstRate: l.gstRate,
              itcEligible: Value(l.itcEligible),
              taxable: ll.taxable,
              gst: ll.gst,
              landedValue: ll.landedValue,
              stockQty: ll.stockQty,
              lotId: lotId,
            ),
          );
      await _writeMovements([inv.movements.last]);
    }
    for (final e in paidModes.entries) {
      await db
          .into(db.supplierPayments)
          .insert(
            SupplierPaymentsCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),
              date: d.date,
              supplierId: Value(d.supplierId),
              billId: Value(billId),
              amount: e.value,
              mode: e.key,
            ),
          );
    }
    return billId;
  }

  /// Reverses a whole bill. Fails (nothing written) if any of its stock has
  /// already been used — reverse those uses first.
  Future<void> reversePurchase(int billId, {String note = ''}) => db.transaction(() async {
    await _reversePurchase(billId, note: note);
    await store.sync.record('purchase_reverse', {'billId': billId, 'note': note});
  });

  Future<void> _reversePurchase(int billId, {String note = ''}) => db.transaction(() async {
    final bill = await (db.select(db.purchaseBills)..where((b) => b.id.equals(billId))).getSingle();
    if (bill.reversed) throw ArgumentError('This bill is already reversed');
    if ((await (db.select(db.debitNotes)..where((n) => n.billId.equals(billId))).get()).isNotEmpty) {
      throw ArgumentError('Items from this bill were returned to the supplier, so the bill cannot be reversed.');
    }
    final inv = await _loadInventory();
    final receipts = activeReceipts(inv, billId);
    final out = <StockMovement>[];
    for (final m in receipts) {
      try {
        out.add(inv.reverse(m.seq, at: DateTime.now(), ref: 'PB$billId-R'));
      } on ArgumentError {
        throw ArgumentError(
          'Some stock from this bill (${store.nameOf(m.itemId)}) is already used, so the bill cannot be reversed.',
        );
      }
    }
    await _writeMovements(out, note: note);
    await (db.update(
      db.purchaseBills,
    )..where((b) => b.id.equals(billId))).write(const PurchaseBillsCompanion(reversed: Value(true)));
    // Money paid on a reversed bill no longer counts against it.
    await (db.update(
      db.supplierPayments,
    )..where((p) => p.billId.equals(billId))).write(const SupplierPaymentsCompanion(cancelled: Value(true)));
  });

  /// Physical count: records the difference as an adjustment (docs R3).
  /// Shortage → adjustment out (FEFO/FIFO lots). Excess → adjustment in at
  /// the current planning cost. Every count is also kept in [StockCounts],
  /// even with no difference (docs R22a).
  /// [countedAt]: when the shelf was counted, for a count taken in from a
  /// helper (docs R22a) — movements posted after it stay on top.
  Future<Rational> recordCount(int itemId, Rational countedQty, {String note = '', DateTime? countedAt}) =>
      db.transaction(() async {
        final diff = await _recordCount(itemId, countedQty, note: note, countedAt: countedAt);
        // A helper's count is news for main even when its own book agreed.
        if (diff != zero || store.sync.isHelper) {
          await store.sync.record('count', {'itemId': itemId, 'qty': rs(countedQty), 'note': note});
        }
        return diff;
      });

  Future<Rational> _recordCount(int itemId, Rational countedQty, {String note = '', DateTime? countedAt}) =>
      db.transaction(() async {
        final at = countedAt ?? DateTime.now();
        await db.into(db.stockCounts).insert(
          StockCountsCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),itemId: itemId, countedAt: at.millisecondsSinceEpoch, counted: countedQty, note: Value(note)),
        );
        final diff = countedAt == null
            ? countedQty - (await _loadInventory()).onHand('$itemId')
            : countAdjustment(
                counted: countedQty,
                countedAt: countedAt,
                movements: [
                  for (final m in await (db.select(db.stockMovements)..where((m) => m.itemId.equals(itemId))).get())
                    (m.qty, m.postedAt == null ? null : DateTime.fromMillisecondsSinceEpoch(m.postedAt!)),
                ],
              );
        await _adjust(itemId, diff, note: note);
        return diff;
      });

  /// Adjustment by [qty] (+ in, − out), ref COUNT. In: at [value] if given,
  /// else the current planning cost. [postedAt] overrides the posting time.
  Future<void> _adjust(int itemId, Rational qty, {String note = '', Rational? value, int? postedAt}) async {
    if (qty == zero) return;
    final inv = await _loadInventory();
    final id = '$itemId';
    if (qty > zero) {
      var v = value;
      if (v == null) {
        final cost =
            store.purchasedUnitCost(id) ??
            (store.formulaForItem(itemId) != null ? FormulaCoster(store).unitCostOf(id) : null);
        if (cost == null) throw MissingCost(id);
        v = qty * cost;
      }
      final lotId = newLotId();
      await db.into(db.lots).insert(LotsCompanion.insert(id: lotId, itemId: itemId, receivedAt: DateTime.now()));
      inv.receive(itemId: id, qty: qty, value: v, at: DateTime.now(), lotId: lotId, type: MovementType.adjustmentIn, ref: 'COUNT');
      await _writeMovements([inv.movements.last], note: note, postedAt: postedAt);
    } else {
      final r = inv.issue(itemId: id, qty: -qty, at: DateTime.now(), type: MovementType.adjustmentOut, ref: 'COUNT');
      await _writeMovements(r.movements, note: note, postedAt: postedAt);
    }
  }

  /// docs R26 — the item's stock unit changes ([from] → its new unit):
  /// 1 [from] = [factor] new units. Every open batch is converted at the
  /// same value; batch number, dates and expiry are kept. Main device only
  /// (a helper's book follows when it takes in the main book).
  Future<void> changeUnit(int itemId, String from, String to, Rational factor) => db.transaction(() async {
    if (store.sync.isHelper) throw StateError('Change the unit on the main device');
    final inv = await _loadInventory();
    final rows = {for (final l in await (db.select(db.lots)..where((l) => l.itemId.equals(itemId))).get()) l.id: l};
    final now = DateTime.now();
    final pairs = inv.changeUnit('$itemId', factor, at: now, newLotId: newLotId, ref: 'UNIT');
    for (final (old, fresh) in pairs) {
      final o = rows[old.id];
      await db.into(db.lots).insert(LotsCompanion.insert(
        id: fresh.id,
        itemId: itemId,
        receivedAt: o?.receivedAt ?? now,
        expiry: Value(o?.expiry),
        batchNo: Value(o?.batchNo ?? ''),
        mfgDate: Value(o?.mfgDate),
      ));
    }
    final n = inv.movements.length - pairs.length * 2;
    await _writeMovements(inv.movements.skip(n), note: 'Unit changed: 1 $from = ${qtyText(factor, maxScale: 6)} $to');
  });

  /// Main device, after taking in a helper entry that happened at [t]: its
  /// stock movements (ids above [afterSeq]) that happened before a count
  /// already saved here are already in what was counted — balance them out
  /// at that count's time (docs R22a). Example: the helper sold 3 at 5 pm,
  /// the owner counted the shelf at 7 pm on main, the helper synced at 8 pm:
  /// the count already saw those 3 gone.
  Future<void> absorbIntoLaterCounts(int afterSeq, DateTime t) async {
    final moves = await (db.select(db.stockMovements)..where((m) => m.id.isBiggerThanValue(afterSeq))).get();
    final qty = <int, Rational>{}, value = <int, Rational>{};
    for (final m in moves) {
      qty[m.itemId] = (qty[m.itemId] ?? zero) + m.qty;
      value[m.itemId] = (value[m.itemId] ?? zero) + m.value;
    }
    for (final MapEntry(key: item, value: q) in qty.entries) {
      if (q == zero) continue;
      final c = await (db.select(db.stockCounts)
            ..where((c) => c.itemId.equals(item) & c.countedAt.isBiggerThanValue(t.millisecondsSinceEpoch))
            ..orderBy([(c) => OrderingTerm.asc(c.countedAt)])
            ..limit(1))
          .getSingleOrNull();
      if (c == null) continue;
      final when = DateTime.fromMillisecondsSinceEpoch(c.countedAt);
      await _adjust(
        item,
        -q,
        value: q < zero ? -value[item]! : null,
        postedAt: c.countedAt,
        note: 'Already in the stock count of ${when.day}/${when.month} ${when.hour}:${'${when.minute}'.padLeft(2, '0')}',
      );
    }
  }

  Future<int> lastMovementId() async =>
      (await db.customSelect('SELECT COALESCE(MAX(id), 0) AS m FROM stock_movements').getSingle()).read<int>('m');

  /// A stock audit: many counts saved together — all or none (docs R22).
  /// Returns the difference per item (counted − book).
  Future<Map<int, Rational>> recordCounts(Map<int, Rational> counted, {String note = ''}) => db.transaction(() async {
    final out = <int, Rational>{};
    for (final e in counted.entries) {
      out[e.key] = await recordCount(e.key, e.value, note: note);
    }
    return out;
  });

  /// Write off wastage / expired stock, optionally from a specific lot.
  Future<Rational> writeOff(int itemId, Rational qty, {String? lotId, String note = ''}) => db.transaction(() async {
    final v = await _writeOff(itemId, qty, lotId: lotId, note: note);
    await store.sync.record('write_off', {'itemId': itemId, 'qty': rs(qty), 'lotId': lotId, 'note': note});
    return v;
  });

  Future<Rational> _writeOff(int itemId, Rational qty, {String? lotId, String note = ''}) => db.transaction(() async {
    final inv = await _loadInventory();
    final r = inv.issue(
      itemId: '$itemId',
      qty: qty,
      at: DateTime.now(),
      type: MovementType.wastage,
      lotId: lotId,
      ref: 'WASTE',
    );
    await _writeMovements(r.movements, note: note);
    return r.cost;
  });

  /// Stock already on the shelf when starting with Rieki (docs R14).
  /// Not a purchase and never profit: movement type "opening".
  Future<void> postOpeningStock(List<OpeningLine> lines, {DateTime? date}) => db.transaction(() async {
    final at = date ?? DateTime.now();
    await _postOpeningStock(lines, date: at);
    await store.sync.record('opening', {'date': at.toIso8601String(), 'lines': [for (final l in lines) openingLineToJson(l)]});
  });

  Future<void> _postOpeningStock(List<OpeningLine> lines, {DateTime? date}) => db.transaction(() async {
    final at = date ?? DateTime.now();
    final valid = lines.where((l) => l.qty > zero).toList();
    if (valid.isEmpty) throw ArgumentError('Enter a quantity for at least one item');
    for (final l in valid) {
      if (l.unitCost == null) {
        throw ArgumentError('Enter the cost per unit for ${store.item(l.itemId)?.name}');
      }
    }
    final inv = await _loadInventory();
    for (final l in valid) {
      final lotId = newLotId();
      await db
          .into(db.lots)
          .insert(
            LotsCompanion.insert(
              id: lotId,
              itemId: l.itemId,
              receivedAt: at,
              expiry: Value(l.expiry),
              batchNo: Value(l.batchNo.trim()),
            ),
          );
      inv.receive(
        itemId: '${l.itemId}',
        qty: l.qty,
        value: l.qty * l.unitCost!,
        at: at,
        lotId: lotId,
        expiry: l.expiry,
        type: MovementType.opening,
        ref: 'OPEN',
      );
      await _writeMovements([inv.movements.last], note: 'Opening stock');
    }
  });
}

class OpeningLine {
  final int itemId;
  Rational qty = zero;
  Rational? unitCost;
  DateTime? expiry;
  String batchNo = '';
  OpeningLine(this.itemId);
}

/// A purchase without a GST bill: no GST on any line, nothing to claim.
void noGstBill(PurchaseDraft d) {
  d.gstBill = false;
  for (final l in d.lines) {
    l
      ..gstRate = zero
      ..itcEligible = false
      ..rateIncludesTax = false;
  }
}
