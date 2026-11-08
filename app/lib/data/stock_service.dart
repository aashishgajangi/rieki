import 'dart:math';

import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'store.dart';

/// All stock changes go through here. Each operation:
///   1. rebuilds the ledger from the database (the source of truth),
///   2. lets the engine decide lots and costs (docs R2, R3),
///   3. writes the new append-only rows in one transaction.

class PurchaseLineDraft {
  int? itemId;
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

  Future<void> _writeMovements(Iterable<StockMovement> ms, {String note = ''}) async {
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
    final complete = d.lines.where((l) => l.itemId != null).toList();
    if (complete.isEmpty) throw ArgumentError('Add at least one item');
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
    final billId = await db
        .into(db.purchaseBills)
        .insert(
          PurchaseBillsCompanion.insert(
            supplierId: Value(d.supplierId),
            billNo: Value(d.billNo.trim()),
            billDate: d.date,
            gstScheme: store.business?.gstScheme ?? GstScheme.regular,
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
              date: d.date,
              supplierId: Value(d.supplierId),
              billId: Value(billId),
              amount: e.value,
              mode: e.key,
            ),
          );
    }
    return billId;
  });

  /// Reverses a whole bill. Fails (nothing written) if any of its stock has
  /// already been used — reverse those uses first.
  Future<void> reversePurchase(int billId, {String note = ''}) => db.transaction(() async {
    final bill = await (db.select(db.purchaseBills)..where((b) => b.id.equals(billId))).getSingle();
    if (bill.reversed) throw ArgumentError('This bill is already reversed');
    if ((await (db.select(db.debitNotes)..where((n) => n.billId.equals(billId))).get()).isNotEmpty) {
      throw ArgumentError('Items from this bill were returned to the supplier, so the bill cannot be reversed.');
    }
    final inv = await _loadInventory();
    final receipts = inv.movements.where((m) => m.ref == 'PB$billId' && m.type == MovementType.purchase).toList();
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
  /// the current planning cost.
  Future<Rational> recordCount(int itemId, Rational countedQty, {String note = ''}) => db.transaction(() async {
    final inv = await _loadInventory();
    final id = '$itemId';
    final diff = countedQty - inv.onHand(id);
    if (diff == zero) return zero;
    if (diff > zero) {
      final cost =
          store.purchasedUnitCost(id) ??
          (store.formulaForItem(itemId) != null ? FormulaCoster(store).unitCostOf(id) : null);
      if (cost == null) throw MissingCost(id);
      final lotId = newLotId();
      await db.into(db.lots).insert(LotsCompanion.insert(id: lotId, itemId: itemId, receivedAt: DateTime.now()));
      inv.receive(
        itemId: id,
        qty: diff,
        value: diff * cost,
        at: DateTime.now(),
        lotId: lotId,
        type: MovementType.adjustmentIn,
        ref: 'COUNT',
      );
      await _writeMovements([inv.movements.last], note: note);
    } else {
      final r = inv.issue(itemId: id, qty: -diff, at: DateTime.now(), type: MovementType.adjustmentOut, ref: 'COUNT');
      await _writeMovements(r.movements, note: note);
    }
    return diff;
  });

  /// Write off wastage / expired stock, optionally from a specific lot.
  Future<Rational> writeOff(int itemId, Rational qty, {String? lotId, String note = ''}) => db.transaction(() async {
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
